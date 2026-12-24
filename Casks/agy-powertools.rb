cask "agy-powertools" do
  version "2.20.21"
  sha256 "53009b502cc8de43e482a08b9169603c493b92c639b4ea79c0284070eafc6622"

  url "https://github.com/WhiteBr1ck/agy-powertools/releases/download/v#{version}/agy-powertools-v#{version}.zip"
  name "Agy Powertools"
  desc "Interface enhancements, session branching and usage statistics for Antigravity"
  homepage "https://github.com/WhiteBr1ck/agy-powertools"

  livecheck do
    url :url
    strategy :github_latest
    regex(/^v(\d+\.\d+\.\d+)$/i)
  end

  depends_on :macos

  # The upstream scripts select Node.js >= 22.13 or Antigravity's agy-node.
  installer script: {
    executable: "/bin/sh",
    args:       ["#{staged_path}/agy-powertools-v#{version}/install.sh"],
    sudo:       false,
  }

  # Homebrew shares :temp only across the two phases of an upgrade or reinstall.
  preflight_steps do
    if_path_exists "launcher.app", base: :temp do
      unless_path_exists "Applications/Antigravity (Powertools).app", base: :home do
        move "launcher.app", "Applications/Antigravity (Powertools).app",
             source_base: :temp, target_base: :home, overwrite: false
        move "launcher-state.json", ".gemini/antigravity/plugin_data/agy-powertools/launcher-state.json",
             source_base: :temp, target_base: :home
      end
    end
  end

  # --keep-settings preserves data but still removes the optional macOS launcher
  # and clears its opt-in flag. Preserve both together for the next install phase.
  uninstall_preflight_steps do
    if_path_exists "Applications/Antigravity (Powertools).app/Contents/Resources/.agy-powertools-launcher",
                   base: :home do
      if_path_exists ".gemini/antigravity/plugin_data/agy-powertools/launcher-state.json", base: :home do
        copy "Applications/Antigravity (Powertools).app", "launcher.app",
             source_base: :home, target_base: :temp, recursive: true
        copy ".gemini/antigravity/plugin_data/agy-powertools/launcher-state.json", "launcher-state.json",
             source_base: :home, target_base: :temp
      end
    end
  end

  uninstall script: {
    executable: "/bin/sh",
    args:       ["#{staged_path}/agy-powertools-v#{version}/uninstall.sh", "--keep-settings"],
    sudo:       false,
  }

  caveats <<~EOS
    Start Antigravity Desktop 2.33+ at least once before installing.
    The installer uses Node.js 22.13+ or Antigravity's bundled agy-node.
    Reopen Antigravity to load the plugin. On macOS it may restart once
    to enable local debugging. Uninstalling keeps your settings and usage data.
  EOS
end
