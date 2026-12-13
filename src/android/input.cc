// Copyright 2026 Elixir Project Authors
// Licensed under the Apache License, Version 2.0
#include <algorithm>
#include <cstdint>
#include <deque>
#include <mutex>
#include <new>
#include <unordered_set>

#include "android/android_internal.h"
#include "bionic/runtime.h"

namespace {

constexpr std::int32_t kTypeKey = 1;
constexpr std::int32_t kTypeMotion = 2;
constexpr std::int32_t kNoEvent = -11;
constexpr std::int32_t kBadValue = -22;

}

struct AInputEvent {
  std::int32_t type = 0;
  bool owned_by_queue = false;
  sherdroidd::android::KeyEventData key;
  sherdroidd::android::MotionEventData motion;
};

struct AInputQueue {
  std::mutex mutex;
  std::deque<AInputEvent*> events;
  std::unordered_set<AInputEvent*> in_flight;
  ALooper* looper = nullptr;
  sherdroidd::android::looper::HostSourceId source = 0;
};

namespace sherdroidd::android {
namespace {

bool QueueReady(void* context) noexcept {
  auto* queue = static_cast<AInputQueue*>(context);
  std::lock_guard<std::mutex> lock(queue->mutex);
  return !queue->events.empty();
}

void Detach(AInputQueue* queue) noexcept {
  ALooper* looper = nullptr;
  looper::HostSourceId source = 0;
  {
    std::lock_guard<std::mutex> lock(queue->mutex);
    std::swap(looper, queue->looper);
    std::swap(source, queue->source);
  }
  if (looper != nullptr) {
    looper::RemoveHostSource(looper, source);
    looper::ReleaseLooper(looper);
  }
}

bool Post(AInputQueue* queue, AInputEvent* event) {
  ALooper* looper = nullptr;
  {
    std::lock_guard<std::mutex> lock(queue->mutex);
    queue->events.push_back(event);
    looper = queue->looper;
    if (looper != nullptr) looper::AcquireLooper(looper);
  }
  if (looper != nullptr) {
    looper::SignalLooper(looper);
    looper::ReleaseLooper(looper);
  }
  return true;
}

const PointerData* Pointer(const AInputEvent* event, std::uint64_t index) {
  if (event == nullptr || event->type != kTypeMotion || index >= event->motion.pointers.size()) return nullptr;
  return &event->motion.pointers[static_cast<std::size_t>(index)];
}

float Axis(const PointerData* pointer, std::int32_t axis) {
  if (pointer == nullptr) return 0.0f;
  switch (axis) {
    case 0: return pointer->x;
    case 1: return pointer->y;
    case 2: return pointer->pressure;
    case 3: return pointer->size;
    case 4: return pointer->touch_major;
    case 5: return pointer->touch_minor;
    case 6: return pointer->tool_major;
    case 7: return pointer->tool_minor;
    case 8: return pointer->orientation;
    case 9: return pointer->axis_vscroll;
    case 10: return pointer->axis_hscroll;
    default: return 0.0f;
  }
}

}

AInputQueue* CreateInputQueue() { return new (std::nothrow) AInputQueue(); }

void DestroyInputQueue(AInputQueue* queue) {
  if (queue == nullptr) return;
  Detach(queue);
  for (AInputEvent* event : queue->events) delete event;
  for (AInputEvent* event : queue->in_flight) delete event;
  delete queue;
}

bool PostKeyEvent(AInputQueue* queue, const KeyEventData& data) {
  if (queue == nullptr) return false;
  try {
    auto* event = new AInputEvent();
    event->type = kTypeKey;
    event->owned_by_queue = true;
    event->key = data;
    return Post(queue, event);
  } catch (...) {
    return false;
  }
}

bool PostMotionEvent(AInputQueue* queue, const MotionEventData& data) {
  if (queue == nullptr || data.pointers.empty()) return false;
  try {
    auto* event = new AInputEvent();
    event->type = kTypeMotion;
    event->owned_by_queue = true;
    event->motion = data;
    return Post(queue, event);
  } catch (...) {
    return false;
  }
}

}

using sherdroidd::android::looper::GuestLooperCallback;

SHERDROIDD_ANDROID_FN(void, AInputQueue_attachLooper)(AInputQueue* queue, ALooper* looper, int ident,
                                                  GuestLooperCallback callback, void* data) noexcept {
  using namespace sherdroidd::android;
  if (queue == nullptr || looper == nullptr) return;
  if (callback == nullptr && (!looper::AllowsNonCallbacks(looper) || ident < 0)) {
    Log(kLogError, "AInputQueue_attachLooper: NULL callback on a looper that does not allow non-callbacks");
    return;
  }
  Detach(queue);
  looper::HostSource source;
  source.ready = &QueueReady;
  source.context = queue;
  source.guest_callback = callback;
  source.ident = callback != nullptr ? looper::kPollCallback : ident;
  source.data = data;
  looper::AcquireLooper(looper);
  const looper::HostSourceId id = looper::AddHostSource(looper, source);
  if (id == 0) {
    looper::ReleaseLooper(looper);
    return;
  }
  std::lock_guard<std::mutex> lock(queue->mutex);
  queue->looper = looper;
  queue->source = id;
}

SHERDROIDD_ANDROID_FN(void, AInputQueue_detachLooper)(AInputQueue* queue) noexcept {
  if (queue != nullptr) sherdroidd::android::Detach(queue);
}

SHERDROIDD_ANDROID_FN(std::int32_t, AInputQueue_hasEvents)(AInputQueue* queue) noexcept {
  if (queue == nullptr) return kBadValue;
  std::lock_guard<std::mutex> lock(queue->mutex);
  return queue->events.empty() ? 0 : 1;
}

SHERDROIDD_ANDROID_FN(std::int32_t, AInputQueue_getEvent)(AInputQueue* queue, AInputEvent** out_event) noexcept {
  if (queue == nullptr || out_event == nullptr) return kBadValue;
  return sherdroidd::android::Guarded<std::int32_t>(kBadValue, [&]() -> std::int32_t {
    std::lock_guard<std::mutex> lock(queue->mutex);
    if (queue->events.empty()) return kNoEvent;
    AInputEvent* event = queue->events.front();
    queue->in_flight.insert(event);
    queue->events.pop_front();
    *out_event = event;
    return 0;
  });
}

SHERDROIDD_ANDROID_FN(std::int32_t, AInputQueue_preDispatchEvent)(AInputQueue* queue, AInputEvent* event) noexcept {
  return 0;
}

SHERDROIDD_ANDROID_FN(void, AInputQueue_finishEvent)(AInputQueue* queue, AInputEvent* event, int handled) noexcept {
  if (queue == nullptr || event == nullptr) return;
  {
    std::lock_guard<std::mutex> lock(queue->mutex);
    if (queue->in_flight.erase(event) == 0) return;
  }
  delete event;
}

SHERDROIDD_ANDROID_FN(AInputQueue*, AInputQueue_fromJava)(void* env, void* input_queue) noexcept { return nullptr; }

SHERDROIDD_ANDROID_FN(std::int32_t, AInputEvent_getType)(const AInputEvent* event) noexcept {
  return event != nullptr ? event->type : 0;
}
SHERDROIDD_ANDROID_FN(std::int32_t, AInputEvent_getDeviceId)(const AInputEvent* event) noexcept {
  if (event == nullptr) return 0;
  return event->type == kTypeKey ? event->key.device_id : event->motion.device_id;
}
SHERDROIDD_ANDROID_FN(std::int32_t, AInputEvent_getSource)(const AInputEvent* event) noexcept {
  if (event == nullptr) return 0;
  return event->type == kTypeKey ? event->key.source : event->motion.source;
}

SHERDROIDD_ANDROID_FN(void, AInputEvent_release)(const AInputEvent* event) noexcept {
  if (event != nullptr && !event->owned_by_queue) delete event;
}
SHERDROIDD_ANDROID_FN(void*, AInputEvent_toJava)(void* env, const AInputEvent* event) noexcept { return nullptr; }
SHERDROIDD_ANDROID_FN(const AInputEvent*, AKeyEvent_fromJava)(void* env, void* key_event) noexcept { return nullptr; }
SHERDROIDD_ANDROID_FN(const AInputEvent*, AMotionEvent_fromJava)(void* env, void* motion_event) noexcept {
  return nullptr;
}

#define SHERDROIDD_KEY_FIELD(T, Name, field)                                              \
  SHERDROIDD_ANDROID_FN(T, AKeyEvent_get##Name)(const AInputEvent* event) noexcept {      \
    return event != nullptr && event->type == kTypeKey ? event->key.field : T{};       \
  }
SHERDROIDD_KEY_FIELD(std::int32_t, Action, action)
SHERDROIDD_KEY_FIELD(std::int32_t, Flags, flags)
SHERDROIDD_KEY_FIELD(std::int32_t, KeyCode, key_code)
SHERDROIDD_KEY_FIELD(std::int32_t, ScanCode, scan_code)
SHERDROIDD_KEY_FIELD(std::int32_t, MetaState, meta_state)
SHERDROIDD_KEY_FIELD(std::int32_t, RepeatCount, repeat_count)
SHERDROIDD_KEY_FIELD(std::int64_t, DownTime, down_time)
SHERDROIDD_KEY_FIELD(std::int64_t, EventTime, event_time)
#undef SHERDROIDD_KEY_FIELD

#define SHERDROIDD_MOTION_FIELD(T, Name, field)                                            \
  SHERDROIDD_ANDROID_FN(T, AMotionEvent_get##Name)(const AInputEvent* event) noexcept {    \
    return event != nullptr && event->type == kTypeMotion ? event->motion.field : T{};  \
  }
SHERDROIDD_MOTION_FIELD(std::int32_t, Action, action)
SHERDROIDD_MOTION_FIELD(std::int32_t, ActionButton, action_button)
SHERDROIDD_MOTION_FIELD(std::int32_t, Flags, flags)
SHERDROIDD_MOTION_FIELD(std::int32_t, MetaState, meta_state)
SHERDROIDD_MOTION_FIELD(std::int32_t, ButtonState, button_state)
SHERDROIDD_MOTION_FIELD(std::int32_t, EdgeFlags, edge_flags)
SHERDROIDD_MOTION_FIELD(std::int32_t, Classification, classification)
SHERDROIDD_MOTION_FIELD(std::int64_t, DownTime, down_time)
SHERDROIDD_MOTION_FIELD(std::int64_t, EventTime, event_time)
SHERDROIDD_MOTION_FIELD(float, XOffset, x_offset)
SHERDROIDD_MOTION_FIELD(float, YOffset, y_offset)
SHERDROIDD_MOTION_FIELD(float, XPrecision, x_precision)
SHERDROIDD_MOTION_FIELD(float, YPrecision, y_precision)
#undef SHERDROIDD_MOTION_FIELD

SHERDROIDD_ANDROID_FN(std::uint64_t, AMotionEvent_getPointerCount)(const AInputEvent* event) noexcept {
  return event != nullptr && event->type == kTypeMotion ? event->motion.pointers.size() : 0;
}

SHERDROIDD_ANDROID_FN(std::int32_t, AMotionEvent_getPointerId)(const AInputEvent* event, std::uint64_t index) noexcept {
  const sherdroidd::android::PointerData* pointer = sherdroidd::android::Pointer(event, index);
  return pointer != nullptr ? pointer->id : -1;
}

SHERDROIDD_ANDROID_FN(std::int32_t, AMotionEvent_getToolType)(const AInputEvent* event, std::uint64_t index) noexcept {
  const sherdroidd::android::PointerData* pointer = sherdroidd::android::Pointer(event, index);
  return pointer != nullptr ? pointer->tool_type : 0;
}

#define SHERDROIDD_POINTER_FIELD(Name, field)                                                                    \
  SHERDROIDD_ANDROID_FN(float, AMotionEvent_get##Name)(const AInputEvent* event, std::uint64_t index) noexcept { \
    const sherdroidd::android::PointerData* pointer = sherdroidd::android::Pointer(event, index);                  \
    return pointer != nullptr ? pointer->field : 0.0f;                                                       \
  }                                                                                                          \
  SHERDROIDD_ANDROID_FN(float, AMotionEvent_getHistorical##Name)(const AInputEvent* event, std::uint64_t index,  \
                                                             std::uint64_t history) noexcept {               \
    return 0.0f;                                                                                             \
  }
SHERDROIDD_POINTER_FIELD(RawX, raw_x)
SHERDROIDD_POINTER_FIELD(RawY, raw_y)
SHERDROIDD_POINTER_FIELD(X, x)
SHERDROIDD_POINTER_FIELD(Y, y)
SHERDROIDD_POINTER_FIELD(Pressure, pressure)
SHERDROIDD_POINTER_FIELD(Size, size)
SHERDROIDD_POINTER_FIELD(TouchMajor, touch_major)
SHERDROIDD_POINTER_FIELD(TouchMinor, touch_minor)
SHERDROIDD_POINTER_FIELD(ToolMajor, tool_major)
SHERDROIDD_POINTER_FIELD(ToolMinor, tool_minor)
SHERDROIDD_POINTER_FIELD(Orientation, orientation)
#undef SHERDROIDD_POINTER_FIELD

SHERDROIDD_ANDROID_FN(float, AMotionEvent_getAxisValue)(const AInputEvent* event, std::int32_t axis,
                                                    std::uint64_t index) noexcept {
  return sherdroidd::android::Axis(sherdroidd::android::Pointer(event, index), axis);
}

SHERDROIDD_ANDROID_FN(std::uint64_t, AMotionEvent_getHistorySize)(const AInputEvent* event) noexcept { return 0; }

SHERDROIDD_ANDROID_FN(std::int64_t, AMotionEvent_getHistoricalEventTime)(const AInputEvent* event,
                                                                     std::uint64_t history) noexcept {
  return 0;
}

SHERDROIDD_ANDROID_FN(float, AMotionEvent_getHistoricalAxisValue)(const AInputEvent* event, std::int32_t axis,
                                                              std::uint64_t index, std::uint64_t history) noexcept {
  return 0.0f;
}

namespace sherdroidd::android {

void RegisterInputExports(bionic::ExportTable& table) {
#define SHERDROIDD_ADD(name) table.Add(kLibandroid, #name, reinterpret_cast<void*>(&sherdroidd_android_##name))
  SHERDROIDD_ADD(AInputQueue_attachLooper);
  SHERDROIDD_ADD(AInputQueue_detachLooper);
  SHERDROIDD_ADD(AInputQueue_hasEvents);
  SHERDROIDD_ADD(AInputQueue_getEvent);
  SHERDROIDD_ADD(AInputQueue_preDispatchEvent);
  SHERDROIDD_ADD(AInputQueue_finishEvent);
  SHERDROIDD_ADD(AInputQueue_fromJava);
  SHERDROIDD_ADD(AInputEvent_getType);
  SHERDROIDD_ADD(AInputEvent_getDeviceId);
  SHERDROIDD_ADD(AInputEvent_getSource);
  SHERDROIDD_ADD(AInputEvent_release);
  SHERDROIDD_ADD(AInputEvent_toJava);
  SHERDROIDD_ADD(AKeyEvent_fromJava);
  SHERDROIDD_ADD(AMotionEvent_fromJava);
  SHERDROIDD_ADD(AKeyEvent_getAction);
  SHERDROIDD_ADD(AKeyEvent_getFlags);
  SHERDROIDD_ADD(AKeyEvent_getKeyCode);
  SHERDROIDD_ADD(AKeyEvent_getScanCode);
  SHERDROIDD_ADD(AKeyEvent_getMetaState);
  SHERDROIDD_ADD(AKeyEvent_getRepeatCount);
  SHERDROIDD_ADD(AKeyEvent_getDownTime);
  SHERDROIDD_ADD(AKeyEvent_getEventTime);
  SHERDROIDD_ADD(AMotionEvent_getAction);
  SHERDROIDD_ADD(AMotionEvent_getActionButton);
  SHERDROIDD_ADD(AMotionEvent_getFlags);
  SHERDROIDD_ADD(AMotionEvent_getMetaState);
  SHERDROIDD_ADD(AMotionEvent_getButtonState);
  SHERDROIDD_ADD(AMotionEvent_getEdgeFlags);
  SHERDROIDD_ADD(AMotionEvent_getClassification);
  SHERDROIDD_ADD(AMotionEvent_getDownTime);
  SHERDROIDD_ADD(AMotionEvent_getEventTime);
  SHERDROIDD_ADD(AMotionEvent_getXOffset);
  SHERDROIDD_ADD(AMotionEvent_getYOffset);
  SHERDROIDD_ADD(AMotionEvent_getXPrecision);
  SHERDROIDD_ADD(AMotionEvent_getYPrecision);
  SHERDROIDD_ADD(AMotionEvent_getPointerCount);
  SHERDROIDD_ADD(AMotionEvent_getPointerId);
  SHERDROIDD_ADD(AMotionEvent_getToolType);
#define SHERDROIDD_ADD_POINTER(Name) \
  SHERDROIDD_ADD(AMotionEvent_get##Name); \
  SHERDROIDD_ADD(AMotionEvent_getHistorical##Name)
  SHERDROIDD_ADD_POINTER(RawX);
  SHERDROIDD_ADD_POINTER(RawY);
  SHERDROIDD_ADD_POINTER(X);
  SHERDROIDD_ADD_POINTER(Y);
  SHERDROIDD_ADD_POINTER(Pressure);
  SHERDROIDD_ADD_POINTER(Size);
  SHERDROIDD_ADD_POINTER(TouchMajor);
  SHERDROIDD_ADD_POINTER(TouchMinor);
  SHERDROIDD_ADD_POINTER(ToolMajor);
  SHERDROIDD_ADD_POINTER(ToolMinor);
  SHERDROIDD_ADD_POINTER(Orientation);
#undef SHERDROIDD_ADD_POINTER
  SHERDROIDD_ADD(AMotionEvent_getAxisValue);
  SHERDROIDD_ADD(AMotionEvent_getHistorySize);
  SHERDROIDD_ADD(AMotionEvent_getHistoricalEventTime);
  SHERDROIDD_ADD(AMotionEvent_getHistoricalAxisValue);
#undef SHERDROIDD_ADD
}

}
