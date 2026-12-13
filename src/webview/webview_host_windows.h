// Copyright 2026 Elixir Project Authors
// Licensed under the Apache License, Version 2.0
#ifndef SHERDROIDD_WEBVIEW_WEBVIEW_HOST_WINDOWS_H_
#define SHERDROIDD_WEBVIEW_WEBVIEW_HOST_WINDOWS_H_

namespace sherdroidd {

inline constexpr wchar_t kWebViewModeFlag[] = L"--sherdroidd-webview";
inline constexpr wchar_t kWebViewControlFlag[] = L"--control";
inline constexpr char kWebViewDataDirEnvironment[] = "SHERDROIDD_WEBVIEW_DATA_DIR";

int WebViewHostMain(int argc, wchar_t** argv);

}

#endif
