cask "hatoba" do
  version "0.9.1"
  sha256 "65beb2a402bac3401392a2da106512819518925c4bee2b9bdb47ee8fa0876f2e"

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
