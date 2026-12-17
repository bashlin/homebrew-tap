cask "agy-context-dashboard" do
  version "1.0.34"
  sha256 "2a489affb434ad3932f46927db938e5582c2783aacbf9be403db5841362ca233"

  url "https://github.com/wycocoyu/agy-context-dashboard/releases/download/v#{version}/antigrative-dashboard-#{version}.zip"
  name "Antigravity Dashboard"
  desc "Context window, token usage and quota dashboard for Antigravity Desktop"
  homepage "https://github.com/wycocoyu/agy-context-dashboard"

  livecheck do
    url :url
    strategy :github_latest
    regex(/^v(\d+(?:\.\d+)+)$/i)
  end

  depends_on formula: "python"
  depends_on :macos

  # The upstream installer discovers the user's configuration via Path.home().
  # postflight_steps would deploy into Homebrew's disposable sandbox HOME.
  installer script: {
    executable: "#{HOMEBREW_PREFIX}/opt/python/bin/python3",
    args:       ["-I", "-B", "#{staged_path}/antigrative-dashboard/manage.py", "install"],
    sudo:       false,
  }

  # Only upgrades and reinstalls share a private temp directory across phases.
  preflight_steps do
    if_path_exists "antigravity-pulse", base: :temp do
      move "antigravity-pulse", ".gemini/config/plugins/antigravity-pulse",
           source_base: :temp, target_base: :home, overwrite: false
    end
    if_path_exists "debug-launcher", base: :temp do
      unless_path_exists "Applications/Antigravity (Debug).app", base: :home do
        move "debug-launcher", "Applications/Antigravity (Debug).app",
             source_base: :temp, target_base: :home, overwrite: false
      end
    end
  end

  # manage.py uninstall removes the runtime (including legacy history) and
  # any optional debug launcher. Leave both in place for its ownership checks.
  uninstall_preflight_steps do
    if_path_exists ".gemini/config/plugins/antigravity-pulse/plugin.json", base: :home do
      copy ".gemini/config/plugins/antigravity-pulse", "antigravity-pulse",
           source_base: :home, target_base: :temp, recursive: true
    end
    if_path_exists "Applications/Antigravity (Debug).app/Contents/MacOS/launcher", base: :home do
      copy "Applications/Antigravity (Debug).app", "debug-launcher",
           source_base: :home, target_base: :temp, recursive: true
    end
  end

  uninstall script: {
    executable: "#{HOMEBREW_PREFIX}/opt/python/bin/python3",
    args:       ["-I", "-B", "#{staged_path}/antigrative-dashboard/manage.py", "uninstall"],
    sudo:       false,
  }

  caveats <<~EOS
    Install Antigravity Desktop before installing this plugin.
    Fully quit and reopen Antigravity after installing, upgrading or uninstalling.
    On Antigravity 2.33+, the inline widget requires a local debugging port.
    Use the plugin's sidebar to relaunch in debug mode if the widget is missing.
  EOS
end
