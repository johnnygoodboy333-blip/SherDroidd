// Copyright 2026 Elixir Project Authors
// Licensed under the Apache License, Version 2.0
//
// The name/description table is adapted from AOSP bionic
// libc/private/bionic_errdefs.h, which carries this notice:
//
//   Copyright (C) 2023 The Android Open Source Project
//   All rights reserved.
//
//   Redistribution and use in source and binary forms, with or without
//   modification, are permitted provided that the following conditions
//   are met:
//    * Redistributions of source code must retain the above copyright
//      notice, this list of conditions and the following disclaimer.
//    * Redistributions in binary form must reproduce the above copyright
//      notice, this list of conditions and the following disclaimer in
//      the documentation and/or other materials provided with the
//      distribution.
//
//   THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
//   "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
//   LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS
//   FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE
//   COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT,
//   INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING,
//   BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS
//   OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED
//   AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
//   OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT
//   OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF
//   SUCH DAMAGE.
#include <windows.h>

#include <cstdio>

#include "bionic/format/format_internal.h"
#include "bionic/guest_constants.h"
#include "bionic/runtime.h"
#include "bionic/text.h"

namespace sherdroidd::bionic::format::internal {
namespace {

struct ErrnoEntry {
  int number;
  const char* name;
  const char* description;
};

#define SHERDROIDD_ERRDEF(name, text) {guest::k##name, #name, text},

constexpr ErrnoEntry kErrnoTable[] = {
    {0, "0", "Success"},
    SHERDROIDD_ERRDEF(EPERM, "Operation not permitted")
    SHERDROIDD_ERRDEF(ENOENT, "No such file or directory")
    SHERDROIDD_ERRDEF(ESRCH, "No such process")
    SHERDROIDD_ERRDEF(EINTR, "Interrupted system call")
    SHERDROIDD_ERRDEF(EIO, "I/O error")
    SHERDROIDD_ERRDEF(ENXIO, "No such device or address")
    SHERDROIDD_ERRDEF(E2BIG, "Argument list too long")
    SHERDROIDD_ERRDEF(ENOEXEC, "Exec format error")
    SHERDROIDD_ERRDEF(EBADF, "Bad file descriptor")
    SHERDROIDD_ERRDEF(ECHILD, "No child processes")
    SHERDROIDD_ERRDEF(EAGAIN, "Try again")
    SHERDROIDD_ERRDEF(ENOMEM, "Out of memory")
    SHERDROIDD_ERRDEF(EACCES, "Permission denied")
    SHERDROIDD_ERRDEF(EFAULT, "Bad address")
    SHERDROIDD_ERRDEF(ENOTBLK, "Block device required")
    SHERDROIDD_ERRDEF(EBUSY, "Device or resource busy")
    SHERDROIDD_ERRDEF(EEXIST, "File exists")
    SHERDROIDD_ERRDEF(EXDEV, "Cross-device link")
    SHERDROIDD_ERRDEF(ENODEV, "No such device")
    SHERDROIDD_ERRDEF(ENOTDIR, "Not a directory")
    SHERDROIDD_ERRDEF(EISDIR, "Is a directory")
    SHERDROIDD_ERRDEF(EINVAL, "Invalid argument")
    SHERDROIDD_ERRDEF(ENFILE, "File table overflow")
    SHERDROIDD_ERRDEF(EMFILE, "Too many open files")
    SHERDROIDD_ERRDEF(ENOTTY, "Inappropriate ioctl for device")
    SHERDROIDD_ERRDEF(ETXTBSY, "Text file busy")
    SHERDROIDD_ERRDEF(EFBIG, "File too large")
    SHERDROIDD_ERRDEF(ENOSPC, "No space left on device")
    SHERDROIDD_ERRDEF(ESPIPE, "Illegal seek")
    SHERDROIDD_ERRDEF(EROFS, "Read-only file system")
    SHERDROIDD_ERRDEF(EMLINK, "Too many links")
    SHERDROIDD_ERRDEF(EPIPE, "Broken pipe")
    SHERDROIDD_ERRDEF(EDOM, "Math argument out of domain of func")
    SHERDROIDD_ERRDEF(ERANGE, "Math result not representable")
    SHERDROIDD_ERRDEF(EDEADLK, "Resource deadlock would occur")
    SHERDROIDD_ERRDEF(ENAMETOOLONG, "File name too long")
    SHERDROIDD_ERRDEF(ENOLCK, "No record locks available")
    SHERDROIDD_ERRDEF(ENOSYS, "Function not implemented")
    SHERDROIDD_ERRDEF(ENOTEMPTY, "Directory not empty")
    SHERDROIDD_ERRDEF(ELOOP, "Too many symbolic links encountered")
    SHERDROIDD_ERRDEF(ENOMSG, "No message of desired type")
    SHERDROIDD_ERRDEF(EIDRM, "Identifier removed")
    SHERDROIDD_ERRDEF(ECHRNG, "Channel number out of range")
    SHERDROIDD_ERRDEF(EL2NSYNC, "Level 2 not synchronized")
    SHERDROIDD_ERRDEF(EL3HLT, "Level 3 halted")
    SHERDROIDD_ERRDEF(EL3RST, "Level 3 reset")
    SHERDROIDD_ERRDEF(ELNRNG, "Link number out of range")
    SHERDROIDD_ERRDEF(EUNATCH, "Protocol driver not attached")
    SHERDROIDD_ERRDEF(ENOCSI, "No CSI structure available")
    SHERDROIDD_ERRDEF(EL2HLT, "Level 2 halted")
    SHERDROIDD_ERRDEF(EBADE, "Invalid exchange")
    SHERDROIDD_ERRDEF(EBADR, "Invalid request descriptor")
    SHERDROIDD_ERRDEF(EXFULL, "Exchange full")
    SHERDROIDD_ERRDEF(ENOANO, "No anode")
    SHERDROIDD_ERRDEF(EBADRQC, "Invalid request code")
    SHERDROIDD_ERRDEF(EBADSLT, "Invalid slot")
    SHERDROIDD_ERRDEF(EBFONT, "Bad font file format")
    SHERDROIDD_ERRDEF(ENOSTR, "Device not a stream")
    SHERDROIDD_ERRDEF(ENODATA, "No data available")
    SHERDROIDD_ERRDEF(ETIME, "Timer expired")
    SHERDROIDD_ERRDEF(ENOSR, "Out of streams resources")
    SHERDROIDD_ERRDEF(ENONET, "Machine is not on the network")
    SHERDROIDD_ERRDEF(ENOPKG, "Package not installed")
    SHERDROIDD_ERRDEF(EREMOTE, "Object is remote")
    SHERDROIDD_ERRDEF(ENOLINK, "Link has been severed")
    SHERDROIDD_ERRDEF(EADV, "Advertise error")
    SHERDROIDD_ERRDEF(ESRMNT, "Srmount error")
    SHERDROIDD_ERRDEF(ECOMM, "Communication error on send")
    SHERDROIDD_ERRDEF(EPROTO, "Protocol error")
    SHERDROIDD_ERRDEF(EMULTIHOP, "Multihop attempted")
    SHERDROIDD_ERRDEF(EDOTDOT, "RFS specific error")
    SHERDROIDD_ERRDEF(EBADMSG, "Not a data message")
    SHERDROIDD_ERRDEF(EOVERFLOW, "Value too large for defined data type")
    SHERDROIDD_ERRDEF(ENOTUNIQ, "Name not unique on network")
    SHERDROIDD_ERRDEF(EBADFD, "File descriptor in bad state")
    SHERDROIDD_ERRDEF(EREMCHG, "Remote address changed")
    SHERDROIDD_ERRDEF(ELIBACC, "Can not access a needed shared library")
    SHERDROIDD_ERRDEF(ELIBBAD, "Accessing a corrupted shared library")
    SHERDROIDD_ERRDEF(ELIBSCN, ".lib section in a.out corrupted")
    SHERDROIDD_ERRDEF(ELIBMAX, "Attempting to link in too many shared libraries")
    SHERDROIDD_ERRDEF(ELIBEXEC, "Cannot exec a shared library directly")
    SHERDROIDD_ERRDEF(EILSEQ, "Illegal byte sequence")
    SHERDROIDD_ERRDEF(ERESTART, "Interrupted system call should be restarted")
    SHERDROIDD_ERRDEF(ESTRPIPE, "Streams pipe error")
    SHERDROIDD_ERRDEF(EUSERS, "Too many users")
    SHERDROIDD_ERRDEF(ENOTSOCK, "Socket operation on non-socket")
    SHERDROIDD_ERRDEF(EDESTADDRREQ, "Destination address required")
    SHERDROIDD_ERRDEF(EMSGSIZE, "Message too long")
    SHERDROIDD_ERRDEF(EPROTOTYPE, "Protocol wrong type for socket")
    SHERDROIDD_ERRDEF(ENOPROTOOPT, "Protocol not available")
    SHERDROIDD_ERRDEF(EPROTONOSUPPORT, "Protocol not supported")
    SHERDROIDD_ERRDEF(ESOCKTNOSUPPORT, "Socket type not supported")
    SHERDROIDD_ERRDEF(EOPNOTSUPP, "Operation not supported on transport endpoint")
    SHERDROIDD_ERRDEF(EPFNOSUPPORT, "Protocol family not supported")
    SHERDROIDD_ERRDEF(EAFNOSUPPORT, "Address family not supported by protocol")
    SHERDROIDD_ERRDEF(EADDRINUSE, "Address already in use")
    SHERDROIDD_ERRDEF(EADDRNOTAVAIL, "Cannot assign requested address")
    SHERDROIDD_ERRDEF(ENETDOWN, "Network is down")
    SHERDROIDD_ERRDEF(ENETUNREACH, "Network is unreachable")
    SHERDROIDD_ERRDEF(ENETRESET, "Network dropped connection because of reset")
    SHERDROIDD_ERRDEF(ECONNABORTED, "Software caused connection abort")
    SHERDROIDD_ERRDEF(ECONNRESET, "Connection reset by peer")
    SHERDROIDD_ERRDEF(ENOBUFS, "No buffer space available")
    SHERDROIDD_ERRDEF(EISCONN, "Transport endpoint is already connected")
    SHERDROIDD_ERRDEF(ENOTCONN, "Transport endpoint is not connected")
    SHERDROIDD_ERRDEF(ESHUTDOWN, "Cannot send after transport endpoint shutdown")
    SHERDROIDD_ERRDEF(ETOOMANYREFS, "Too many references: cannot splice")
    SHERDROIDD_ERRDEF(ETIMEDOUT, "Connection timed out")
    SHERDROIDD_ERRDEF(ECONNREFUSED, "Connection refused")
    SHERDROIDD_ERRDEF(EHOSTDOWN, "Host is down")
    SHERDROIDD_ERRDEF(EHOSTUNREACH, "No route to host")
    SHERDROIDD_ERRDEF(EALREADY, "Operation already in progress")
    SHERDROIDD_ERRDEF(EINPROGRESS, "Operation now in progress")
    SHERDROIDD_ERRDEF(ESTALE, "Stale NFS file handle")
    SHERDROIDD_ERRDEF(EUCLEAN, "Structure needs cleaning")
    SHERDROIDD_ERRDEF(ENOTNAM, "Not a XENIX named type file")
    SHERDROIDD_ERRDEF(ENAVAIL, "No XENIX semaphores available")
    SHERDROIDD_ERRDEF(EISNAM, "Is a named type file")
    SHERDROIDD_ERRDEF(EREMOTEIO, "Remote I/O error")
    SHERDROIDD_ERRDEF(EDQUOT, "Quota exceeded")
    SHERDROIDD_ERRDEF(ENOMEDIUM, "No medium found")
    SHERDROIDD_ERRDEF(EMEDIUMTYPE, "Wrong medium type")
    SHERDROIDD_ERRDEF(ECANCELED, "Operation Canceled")
    SHERDROIDD_ERRDEF(ENOKEY, "Required key not available")
    SHERDROIDD_ERRDEF(EKEYEXPIRED, "Key has expired")
    SHERDROIDD_ERRDEF(EKEYREVOKED, "Key has been revoked")
    SHERDROIDD_ERRDEF(EKEYREJECTED, "Key was rejected by service")
    SHERDROIDD_ERRDEF(EOWNERDEAD, "Owner died")
    SHERDROIDD_ERRDEF(ENOTRECOVERABLE, "State not recoverable")
    SHERDROIDD_ERRDEF(ERFKILL, "Operation not possible due to RF-kill")
    SHERDROIDD_ERRDEF(EHWPOISON, "Memory page has hardware error")
};

#undef SHERDROIDD_ERRDEF

const ErrnoEntry* FindErrno(int number) noexcept {
  for (const ErrnoEntry& entry : kErrnoTable) {
    if (entry.number == number) return &entry;
  }
  return nullptr;
}

}

const char* ErrnoName(int guest_errno) noexcept {
  const ErrnoEntry* entry = FindErrno(guest_errno);
  return entry != nullptr ? entry->name : nullptr;
}

const char* ErrnoMessage(int guest_errno) noexcept { return text::ErrorMessage(guest_errno); }

[[noreturn]] void AbortProcess() noexcept { HostFailFast(134); }

[[noreturn]] void FatalError(const char* message) noexcept {
  HostLog(kLogFatal, "libc", message);
  HostLogFlush();
  AbortProcess();
}

}

extern "C" const char* sherdroidd_format_fallback_error_message(int guest_errno) {
  using sherdroidd::bionic::format::internal::kErrnoTable;
  for (const auto& entry : kErrnoTable) {
    if (entry.number == guest_errno) return entry.description;
  }
  thread_local char buffer[32];
  std::snprintf(buffer, sizeof(buffer), "Unknown error %d", guest_errno);
  return buffer;
}
#pragma comment(linker, \
                "/alternatename:?ErrorMessage@text@bionic@sherdroidd@@YAPEBDH@Z=sherdroidd_format_fallback_error_message")
