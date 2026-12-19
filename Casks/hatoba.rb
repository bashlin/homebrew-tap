cask "hatoba" do
  version "0.9.2"
  sha256 "6e419f3bbe88ed08205e3b9175e4593e557ac63468d2914542b95db678ce09c1"

  url "https://github.com/scarletkc/Hatoba/releases/download/v#{version}/Hatoba_#{version}_macos-apple-silicon.dmg"
  name "Hatoba"
  desc "Desktop SSH client with AI assistant and end-to-end encrypted sync"
  homepage "https://github.com/scarletkc/Hatoba"

  livecheck do
    url :url
    strategy :github_latest
    regex(/^v(\d+(?:\.\d+)+)$/i)
  end

  auto_updates true
  depends_on arch: :arm64
  depends_on macos: :ventura

  app "Hatoba.app"

  uninstall quit: "app.hatoba.desktop"

  zap trash: [
    "~/Library/Application Support/app.hatoba.desktop",
    "~/Library/Caches/app.hatoba.desktop",
    "~/Library/Logs/app.hatoba.desktop",
    "~/Library/Preferences/app.hatoba.desktop.plist",
    "~/Library/Saved Application State/app.hatoba.desktop.savedState",
    "~/Library/WebKit/app.hatoba.desktop",
  ]

  caveats <<~EOS
    Hatoba is ad-hoc signed and not notarized by Apple.
    If macOS blocks the first launch, open System Settings -> Privacy & Security
    and click Open Anyway. After updating, choose Always Allow if macOS prompts
    for keychain access so encrypted sync continues to work.
  EOS
end
