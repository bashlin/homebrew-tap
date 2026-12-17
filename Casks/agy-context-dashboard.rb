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

  # The upstream uninstaller deletes the entire runtime. Declarative uninstall
  # steps also run during upgrades and reinstalls and cannot test this condition.
  uninstall_preflight do
    next if Homebrew.running_command != "uninstall"

    system_command "#{HOMEBREW_PREFIX}/opt/python/bin/python3",
                   args:         ["-I", "-B", staged_path/"antigrative-dashboard/manage.py", "uninstall"],
                   print_stdout: true
  end

  uninstall rmdir: "~/Library/Application Support/AntigravityPulse"

  caveats <<~EOS
    Install Antigravity Desktop before installing this plugin.
    Fully quit and reopen Antigravity after installing, upgrading or uninstalling.
    On Antigravity 2.33+, the inline widget requires a local debugging port.
    Use the plugin's sidebar to relaunch in debug mode if the widget is missing.
  EOS
end
