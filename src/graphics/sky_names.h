// Copyright 2026 Elixir Project Authors
// Licensed under the Apache License, Version 2.0
#ifndef SHERDROIDD_GRAPHICS_SKY_NAMES_H_
#define SHERDROIDD_GRAPHICS_SKY_NAMES_H_

#include <array>
#include <string_view>

namespace sherdroidd {

inline constexpr std::array<std::string_view, 8> kSkyNames = {"clear", "clouds", "sunset", "dusk",
                                                             "rain",  "storm",  "snow",   "aurora"};

constexpr bool IsKnownSkyName(std::string_view name) {
  for (const std::string_view known : kSkyNames) {
    if (known == name) return true;
  }
  return false;
}

}

#endif
