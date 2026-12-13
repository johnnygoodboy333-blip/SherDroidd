// Copyright 2026 Elixir Project Authors
// Licensed under the Apache License, Version 2.0
//
// Ported from Mocktail stubs/libegl_stub.cc (Apache-2.0, Copyright 2026
// Mocktail Project Authors). Modified by SherDroidd.
#include <cstdint>
#include <cstring>

#include "android/android_internal.h"
#include "bionic/runtime.h"

namespace {

using EGLBoolean = std::uint32_t;
using EGLint = std::int32_t;
using EGLenum = std::uint32_t;
using EGLDisplay = void*;
using EGLConfig = void*;
using EGLContext = void*;
using EGLSurface = void*;

constexpr EGLBoolean kEglTrue = 1;
constexpr EGLBoolean kEglFalse = 0;
constexpr EGLint kEglSuccess = 0x3000;
constexpr EGLint kEglNotInitialized = 0x3001;
constexpr EGLint kEglBadAttribute = 0x3004;
constexpr EGLint kEglBadDisplay = 0x3008;
constexpr EGLenum kEglOpenGlesApi = 0x30a0;
constexpr EGLint kEglReadSurface = 0x305A;

thread_local EGLint t_last_error = kEglSuccess;
thread_local EGLContext t_current_context = nullptr;
thread_local EGLSurface t_current_draw = nullptr;
thread_local EGLSurface t_current_read = nullptr;

constexpr EGLDisplay kActiveDisplay = nullptr;

void SetError(EGLint error) { t_last_error = error; }

}

SHERDROIDD_ANDROID_FN(EGLDisplay, eglGetDisplay)(void* native_display) noexcept {
  SetError(kEglNotInitialized);
  return kActiveDisplay;
}

SHERDROIDD_ANDROID_FN(EGLBoolean, eglInitialize)(EGLDisplay display, EGLint* major, EGLint* minor) noexcept {
  SetError(kEglBadDisplay);
  return kEglFalse;
}

SHERDROIDD_ANDROID_FN(EGLBoolean, eglBindAPI)(EGLenum api) noexcept {
  if (api != kEglOpenGlesApi) {
    SetError(kEglBadAttribute);
    return kEglFalse;
  }
  SetError(kEglSuccess);
  return kEglTrue;
}

SHERDROIDD_ANDROID_FN(EGLBoolean, eglChooseConfig)(EGLDisplay display, const EGLint* attributes, EGLConfig* configs,
                                               EGLint config_size, EGLint* num_config) noexcept {
  SetError(kEglBadDisplay);
  return kEglFalse;
}

SHERDROIDD_ANDROID_FN(EGLBoolean, eglGetConfigAttrib)(EGLDisplay display, EGLConfig config, EGLint attribute,
                                                  EGLint* value) noexcept {
  SetError(kEglBadDisplay);
  return kEglFalse;
}

SHERDROIDD_ANDROID_FN(EGLSurface, eglCreateWindowSurface)(EGLDisplay display, EGLConfig config, void* native_window,
                                                      const EGLint* attributes) noexcept {
  SetError(kEglBadDisplay);
  return nullptr;
}

SHERDROIDD_ANDROID_FN(EGLSurface, eglCreatePbufferSurface)(EGLDisplay display, EGLConfig config,
                                                       const EGLint* attributes) noexcept {
  SetError(kEglBadDisplay);
  return nullptr;
}

SHERDROIDD_ANDROID_FN(EGLContext, eglCreateContext)(EGLDisplay display, EGLConfig config, EGLContext share,
                                                const EGLint* attributes) noexcept {
  SetError(kEglBadDisplay);
  return nullptr;
}

SHERDROIDD_ANDROID_FN(EGLBoolean, eglMakeCurrent)(EGLDisplay display, EGLSurface draw, EGLSurface read,
                                              EGLContext context) noexcept {
  SetError(kEglBadDisplay);
  return kEglFalse;
}

SHERDROIDD_ANDROID_FN(EGLContext, eglGetCurrentContext)() noexcept { return t_current_context; }

SHERDROIDD_ANDROID_FN(EGLSurface, eglGetCurrentSurface)(EGLint read_draw) noexcept {
  return read_draw == kEglReadSurface ? t_current_read : t_current_draw;
}

SHERDROIDD_ANDROID_FN(EGLDisplay, eglGetCurrentDisplay)() noexcept {
  return t_current_context != nullptr ? kActiveDisplay : nullptr;
}

SHERDROIDD_ANDROID_FN(EGLBoolean, eglSwapBuffers)(EGLDisplay display, EGLSurface surface) noexcept {
  SetError(kEglBadDisplay);
  return kEglFalse;
}

SHERDROIDD_ANDROID_FN(EGLBoolean, eglSwapInterval)(EGLDisplay display, EGLint interval) noexcept {
  SetError(kEglBadDisplay);
  return kEglFalse;
}

SHERDROIDD_ANDROID_FN(EGLBoolean, eglQuerySurface)(EGLDisplay display, EGLSurface surface, EGLint attribute,
                                               EGLint* value) noexcept {
  SetError(kEglBadDisplay);
  return kEglFalse;
}

SHERDROIDD_ANDROID_FN(const char*, eglQueryString)(EGLDisplay display, EGLint name) noexcept {
  SetError(kEglBadDisplay);
  return nullptr;
}

SHERDROIDD_ANDROID_FN(EGLBoolean, eglDestroyContext)(EGLDisplay display, EGLContext context) noexcept {
  SetError(kEglBadDisplay);
  return kEglFalse;
}

SHERDROIDD_ANDROID_FN(EGLBoolean, eglDestroySurface)(EGLDisplay display, EGLSurface surface) noexcept {
  SetError(kEglBadDisplay);
  return kEglFalse;
}

SHERDROIDD_ANDROID_FN(EGLBoolean, eglTerminate)(EGLDisplay display) noexcept {
  SetError(kEglBadDisplay);
  return kEglFalse;
}

SHERDROIDD_ANDROID_FN(EGLint, eglGetError)() noexcept {
  const EGLint error = t_last_error;
  t_last_error = kEglSuccess;
  return error;
}

SHERDROIDD_ANDROID_FN(void*, eglGetProcAddress)(const char* name) noexcept {
  if (name == nullptr) return nullptr;
  if (std::strcmp(name, "eglGetProcAddress") == 0) return reinterpret_cast<void*>(&sherdroidd_android_eglGetProcAddress);
  return sherdroidd::android::FindGlesEntryPoint(name);
}

namespace sherdroidd::android {
namespace {

struct EglEntry {
  const char* name;
  void* address;
};

#define SHERDROIDD_EGL(name) EglEntry{#name, reinterpret_cast<void*>(&sherdroidd_android_##name)}
const EglEntry kEglEntries[] = {
    SHERDROIDD_EGL(eglBindAPI),          SHERDROIDD_EGL(eglChooseConfig),       SHERDROIDD_EGL(eglCreateContext),
    SHERDROIDD_EGL(eglCreatePbufferSurface), SHERDROIDD_EGL(eglCreateWindowSurface), SHERDROIDD_EGL(eglDestroyContext),
    SHERDROIDD_EGL(eglDestroySurface),   SHERDROIDD_EGL(eglGetConfigAttrib),    SHERDROIDD_EGL(eglGetCurrentContext),
    SHERDROIDD_EGL(eglGetCurrentDisplay), SHERDROIDD_EGL(eglGetCurrentSurface), SHERDROIDD_EGL(eglGetDisplay),
    SHERDROIDD_EGL(eglGetError),         SHERDROIDD_EGL(eglInitialize),         SHERDROIDD_EGL(eglMakeCurrent),
    SHERDROIDD_EGL(eglQueryString),      SHERDROIDD_EGL(eglQuerySurface),       SHERDROIDD_EGL(eglSwapBuffers),
    SHERDROIDD_EGL(eglSwapInterval),     SHERDROIDD_EGL(eglTerminate),
};
#undef SHERDROIDD_EGL

}

void* FindEglEntryPoint(const char* name) noexcept {
  for (const EglEntry& entry : kEglEntries) {
    if (std::strcmp(entry.name, name) == 0) return entry.address;
  }
  return nullptr;
}

void RegisterEglExports(bionic::ExportTable& table) {
  for (const EglEntry& entry : kEglEntries) table.Add(kLibEgl, entry.name, entry.address);
  table.Add(kLibEgl, "eglGetProcAddress", reinterpret_cast<void*>(&sherdroidd_android_eglGetProcAddress));
}

}
