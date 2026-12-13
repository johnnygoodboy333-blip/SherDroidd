// Copyright 2026 Elixir Project Authors
// Licensed under the Apache License, Version 2.0
#ifndef SHERDROIDD_LAUNCHER_CORE_RELEASES_H_
#define SHERDROIDD_LAUNCHER_CORE_RELEASES_H_

#include <cstdint>
#include <string>
#include <string_view>
#include <vector>

#include "core/game_shortcuts.h"
#include "core/update.h"

namespace sherdroidd::launcher {

struct SherDroiddRelease {
  std::string tag;
  std::string version;
  std::string name;
  std::string notes;
  std::string published;
  std::string page_url;
  std::string download_url;
  std::string sha256;
  std::uint64_t size = 0;
  bool prerelease = false;
};

std::wstring ReleasesApiUrl();

bool ParseReleases(std::string_view json_text, std::vector<SherDroiddRelease>* releases, std::string* error);

std::string PlainReleaseNotes(std::string_view markdown);

const SherDroiddRelease* NewestRelease(const std::vector<SherDroiddRelease>& releases);

bool ReleaseCanBeInstalled(const SherDroiddRelease& release);

UpdateManifest ManifestForRelease(const SherDroiddRelease& release);

struct ReleaseList {
  bool ok = false;
  std::vector<SherDroiddRelease> releases;
  std::wstring error;
};

ReleaseList FetchReleases(const HttpGetFunction& get);

inline constexpr std::int64_t kReleaseListMaxAgeSeconds = 15 * 60;

ReleaseList FetchReleasesCached(const HttpGetFunction& get, const std::wstring& cache_file, std::int64_t now,
                                bool fresh);

}

#endif
