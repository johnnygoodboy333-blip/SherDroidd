// Copyright 2026 Elixir Project Authors
// Licensed under the Apache License, Version 2.0
#include <windows.h>

#include <cmath>
#include <cstdint>
#include <new>
#include <string>

#include "android/android_internal.h"
#include "bionic/runtime.h"
#include "platform/windows/guest_tls.h"

namespace guest = sherdroidd::bionic::guest;

struct AStorageManager {};
struct AObbInfo {};
struct AThermalManager {};

namespace {

constexpr std::int32_t kObbCouldNotMount = 21;
constexpr std::int32_t kObbNotMounted = 23;
constexpr int kThermalStatusError = -1;

using ObbCallback = sherdroidd::abi::SysvFn<void(const char*, std::int32_t, void*)>;

struct ObbNotification {
  ObbCallback callback;
  std::string filename;
  std::int32_t state;
  void* data;
};

DWORD WINAPI DeliverObbNotification(void* parameter) {
  auto* notification = static_cast<ObbNotification*>(parameter);
  sherdroidd::platform::EnsureGuestThread();
  notification->callback(notification->filename.c_str(), notification->state, notification->data);
  delete notification;
  return 0;
}

void NotifyObb(ObbCallback callback, const char* filename, std::int32_t state, void* data) noexcept {
  if (callback == nullptr) return;
  sherdroidd::android::GuardedVoid([&] {
    auto* notification = new ObbNotification{callback, filename != nullptr ? filename : "", state, data};
    HANDLE thread = CreateThread(nullptr, 0, &DeliverObbNotification, notification, 0, nullptr);
    if (thread == nullptr) {
      delete notification;
      sherdroidd::android::Log(sherdroidd::android::kLogError, "cannot start the OBB callback thread");
      return;
    }
    CloseHandle(thread);
  });
}

}

SHERDROIDD_ANDROID_FN(AStorageManager*, AStorageManager_new)() noexcept { return new (std::nothrow) AStorageManager(); }

SHERDROIDD_ANDROID_FN(void, AStorageManager_delete)(AStorageManager* manager) noexcept { delete manager; }

SHERDROIDD_ANDROID_FN(void, AStorageManager_mountObb)(AStorageManager* manager, const char* filename, const char* key,
                                                  ObbCallback callback, void* data) noexcept {
  if (manager != nullptr) NotifyObb(callback, filename, kObbCouldNotMount, data);
}

SHERDROIDD_ANDROID_FN(void, AStorageManager_unmountObb)(AStorageManager* manager, const char* filename, int force,
                                                    ObbCallback callback, void* data) noexcept {
  if (manager != nullptr) NotifyObb(callback, filename, kObbNotMounted, data);
}

SHERDROIDD_ANDROID_FN(int, AStorageManager_isObbMounted)(AStorageManager* manager, const char* filename) noexcept {
  return 0;
}

SHERDROIDD_ANDROID_FN(const char*, AStorageManager_getMountedObbPath)(AStorageManager* manager,
                                                                  const char* filename) noexcept {
  return nullptr;
}

SHERDROIDD_ANDROID_FN(AObbInfo*, AObbScanner_getObbInfo)(const char* filename) noexcept { return nullptr; }
SHERDROIDD_ANDROID_FN(void, AObbInfo_delete)(AObbInfo* info) noexcept { delete info; }
SHERDROIDD_ANDROID_FN(const char*, AObbInfo_getPackageName)(AObbInfo* info) noexcept { return nullptr; }
SHERDROIDD_ANDROID_FN(std::int32_t, AObbInfo_getVersion)(AObbInfo* info) noexcept { return 0; }
SHERDROIDD_ANDROID_FN(std::int32_t, AObbInfo_getFlags)(AObbInfo* info) noexcept { return 0; }

SHERDROIDD_ANDROID_FN(AThermalManager*, AThermal_acquireManager)() noexcept {
  return new (std::nothrow) AThermalManager();
}

SHERDROIDD_ANDROID_FN(void, AThermal_releaseManager)(AThermalManager* manager) noexcept { delete manager; }

SHERDROIDD_ANDROID_FN(int, AThermal_getCurrentThermalStatus)(AThermalManager* manager) noexcept {
  return kThermalStatusError;
}

SHERDROIDD_ANDROID_FN(int, AThermal_registerThermalStatusListener)(AThermalManager* manager, void* callback,
                                                               void* data) noexcept {
  if (manager == nullptr || callback == nullptr) return guest::kEINVAL;
  return guest::kEPIPE;
}

SHERDROIDD_ANDROID_FN(int, AThermal_unregisterThermalStatusListener)(AThermalManager* manager, void* callback,
                                                                 void* data) noexcept {
  return guest::kEINVAL;
}

SHERDROIDD_ANDROID_FN(float, AThermal_getThermalHeadroom)(AThermalManager* manager, int forecast_seconds) noexcept {
  return std::nanf("");
}

SHERDROIDD_ANDROID_FN(int, AThermal_getThermalHeadroomThresholds)(AThermalManager* manager, const void** thresholds,
                                                              std::uint64_t* size) noexcept {
  if (manager == nullptr || thresholds == nullptr || size == nullptr || *thresholds != nullptr) return guest::kEINVAL;
  return guest::kENOSYS;
}

SHERDROIDD_ANDROID_FN(bool, ATrace_isEnabled)() noexcept { return false; }
SHERDROIDD_ANDROID_FN(void, ATrace_beginSection)(const char* name) noexcept {}
SHERDROIDD_ANDROID_FN(void, ATrace_endSection)() noexcept {}
SHERDROIDD_ANDROID_FN(void, ATrace_beginAsyncSection)(const char* name, std::int32_t cookie) noexcept {}
SHERDROIDD_ANDROID_FN(void, ATrace_endAsyncSection)(const char* name, std::int32_t cookie) noexcept {}
SHERDROIDD_ANDROID_FN(void, ATrace_setCounter)(const char* name, std::int64_t value) noexcept {}

namespace sherdroidd::android {

void RegisterServiceExports(bionic::ExportTable& table) {
#define SHERDROIDD_ADD(name) table.Add(kLibandroid, #name, reinterpret_cast<void*>(&sherdroidd_android_##name))
  SHERDROIDD_ADD(AStorageManager_new);
  SHERDROIDD_ADD(AStorageManager_delete);
  SHERDROIDD_ADD(AStorageManager_mountObb);
  SHERDROIDD_ADD(AStorageManager_unmountObb);
  SHERDROIDD_ADD(AStorageManager_isObbMounted);
  SHERDROIDD_ADD(AStorageManager_getMountedObbPath);
  SHERDROIDD_ADD(AObbScanner_getObbInfo);
  SHERDROIDD_ADD(AObbInfo_delete);
  SHERDROIDD_ADD(AObbInfo_getPackageName);
  SHERDROIDD_ADD(AObbInfo_getVersion);
  SHERDROIDD_ADD(AObbInfo_getFlags);
  SHERDROIDD_ADD(AThermal_acquireManager);
  SHERDROIDD_ADD(AThermal_releaseManager);
  SHERDROIDD_ADD(AThermal_getCurrentThermalStatus);
  SHERDROIDD_ADD(AThermal_registerThermalStatusListener);
  SHERDROIDD_ADD(AThermal_unregisterThermalStatusListener);
  SHERDROIDD_ADD(AThermal_getThermalHeadroom);
  SHERDROIDD_ADD(AThermal_getThermalHeadroomThresholds);
  SHERDROIDD_ADD(ATrace_isEnabled);
  SHERDROIDD_ADD(ATrace_beginSection);
  SHERDROIDD_ADD(ATrace_endSection);
  SHERDROIDD_ADD(ATrace_beginAsyncSection);
  SHERDROIDD_ADD(ATrace_endAsyncSection);
  SHERDROIDD_ADD(ATrace_setCounter);
#undef SHERDROIDD_ADD
}

}
