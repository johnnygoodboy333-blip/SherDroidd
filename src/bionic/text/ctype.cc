// Copyright 2026 Elixir Project Authors
// Licensed under the Apache License, Version 2.0
//
// The predicates follow bionic's inline definitions (libc/include/ctype.h,
// BSD-2-Clause, Copyright (C) 2008 The Android Open Source Project). The
// _C_ctype_ table is OpenBSD's libc/gen/ctype_.c as shipped in bionic:
//
//   Copyright (c) 1989 The Regents of the University of California.
//   All rights reserved.
//   (c) UNIX System Laboratories, Inc.
//   Redistribution and use in source and binary forms, with or without
//   modification, are permitted provided that the following conditions
//   are met:
//   1. Redistributions of source code must retain the above copyright
//      notice, this list of conditions and the following disclaimer.
//   2. Redistributions in binary form must reproduce the above copyright
//      notice, this list of conditions and the following disclaimer in the
//      documentation and/or other materials provided with the distribution.
//   3. Neither the name of the University nor the names of its contributors
//      may be used to endorse or promote products derived from this software
//      without specific prior written permission.
//   THIS SOFTWARE IS PROVIDED BY THE REGENTS AND CONTRIBUTORS ``AS IS'' AND
//   ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
//   IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
//   ARE DISCLAIMED.
#include "bionic/runtime.h"
#include "bionic/text/text_internal.h"

namespace {

namespace ti = sherdroidd::bionic::text_internal;

constexpr char kU = 0x01;
constexpr char kL = 0x02;
constexpr char kN = 0x04;
constexpr char kS = 0x08;
constexpr char kP = 0x10;
constexpr char kC = 0x20;
constexpr char kX = 0x40;
constexpr char kB = static_cast<char>(0x80);

constexpr char kCtypeTable[1 + 256] = {
    0,
    kC, kC, kC, kC, kC, kC, kC, kC,
    kC, kC | kS, kC | kS, kC | kS, kC | kS, kC | kS, kC, kC,
    kC, kC, kC, kC, kC, kC, kC, kC,
    kC, kC, kC, kC, kC, kC, kC, kC,
    static_cast<char>(kS | kB), kP, kP, kP, kP, kP, kP, kP,
    kP, kP, kP, kP, kP, kP, kP, kP,
    kN, kN, kN, kN, kN, kN, kN, kN,
    kN, kN, kP, kP, kP, kP, kP, kP,
    kP, kU | kX, kU | kX, kU | kX, kU | kX, kU | kX, kU | kX, kU,
    kU, kU, kU, kU, kU, kU, kU, kU,
    kU, kU, kU, kU, kU, kU, kU, kU,
    kU, kU, kU, kP, kP, kP, kP, kP,
    kP, kL | kX, kL | kX, kL | kX, kL | kX, kL | kX, kL | kX, kL,
    kL, kL, kL, kL, kL, kL, kL, kL,
    kL, kL, kL, kL, kL, kL, kL, kL,
    kL, kL, kL, kP, kP, kP, kP, kC,
};

}

extern "C" const char* sherdroidd_bionic__ctype_ = kCtypeTable;

SHERDROIDD_BIONIC_FN(int, isalnum)(int c) noexcept { return ti::IsAlnum(c); }
SHERDROIDD_BIONIC_FN(int, isalpha)(int c) noexcept { return ti::IsAlpha(c); }
SHERDROIDD_BIONIC_FN(int, isblank)(int c) noexcept { return ti::IsBlank(c); }
SHERDROIDD_BIONIC_FN(int, iscntrl)(int c) noexcept { return ti::IsCntrl(c); }
SHERDROIDD_BIONIC_FN(int, isdigit)(int c) noexcept { return ti::IsDigit(c); }
SHERDROIDD_BIONIC_FN(int, isgraph)(int c) noexcept { return ti::IsGraph(c); }
SHERDROIDD_BIONIC_FN(int, islower)(int c) noexcept { return ti::IsLower(c); }
SHERDROIDD_BIONIC_FN(int, isprint)(int c) noexcept { return ti::IsPrint(c); }
SHERDROIDD_BIONIC_FN(int, ispunct)(int c) noexcept { return ti::IsPunct(c); }
SHERDROIDD_BIONIC_FN(int, isspace)(int c) noexcept { return ti::IsSpace(c); }
SHERDROIDD_BIONIC_FN(int, isupper)(int c) noexcept { return ti::IsUpper(c); }
SHERDROIDD_BIONIC_FN(int, isxdigit)(int c) noexcept { return ti::IsXdigit(c); }
SHERDROIDD_BIONIC_FN(int, isascii)(int c) noexcept { return static_cast<unsigned>(c) < 0x80; }
SHERDROIDD_BIONIC_FN(int, toascii)(int c) noexcept { return c & 0x7f; }
SHERDROIDD_BIONIC_FN(int, tolower)(int c) noexcept { return ti::ToLower(c); }
SHERDROIDD_BIONIC_FN(int, toupper)(int c) noexcept { return ti::ToUpper(c); }
SHERDROIDD_BIONIC_FN(int, _tolower)(int c) noexcept { return c | 0x20; }
SHERDROIDD_BIONIC_FN(int, _toupper)(int c) noexcept { return c ^ 0x20; }

namespace sherdroidd::bionic::text_internal {

void RegisterCtypeExports(ExportTable& table) {
  table.Add(kLibc, "_ctype_", reinterpret_cast<void*>(&sherdroidd_bionic__ctype_));
  SHERDROIDD_TEXT_EXPORT(table, kLibc, isalnum);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, isalpha);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, isblank);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, iscntrl);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, isdigit);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, isgraph);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, islower);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, isprint);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, ispunct);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, isspace);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, isupper);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, isxdigit);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, isascii);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, toascii);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, tolower);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, toupper);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, _tolower);
  SHERDROIDD_TEXT_EXPORT(table, kLibc, _toupper);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, isalnum_l, isalnum);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, isalpha_l, isalpha);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, isblank_l, isblank);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, iscntrl_l, iscntrl);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, isdigit_l, isdigit);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, isgraph_l, isgraph);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, islower_l, islower);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, isprint_l, isprint);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, ispunct_l, ispunct);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, isspace_l, isspace);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, isupper_l, isupper);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, isxdigit_l, isxdigit);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, tolower_l, tolower);
  SHERDROIDD_TEXT_ALIAS(table, kLibc, toupper_l, toupper);
}

}
