cask "otodrop" do
  version "1.3.2"
  sha256 "171824ea71cfa9a988c6f017c26147a31778e5636ecba719ff284dd2702676b4"

  url "https://github.com/mcc311/otodrop/releases/download/v#{version}/OtoDrop.dmg"
  name "OtoDrop"
  desc "Menu bar app that saves online videos as MP3 or MP4"
  homepage "https://otodrop.mcc311.me/"

  auto_updates true
  depends_on macos: :sonoma

  app "OtoDrop.app"

  uninstall quit: "io.github.mcc311.otodrop"

  zap trash: [
    "~/Library/Application Support/OtoDrop",
    "~/Library/Caches/io.github.mcc311.otodrop",
    "~/Library/HTTPStorages/io.github.mcc311.otodrop",
    "~/Library/HTTPStorages/io.github.mcc311.otodrop.binarycookies",
    "~/Library/Preferences/io.github.mcc311.otodrop.plist",
  ]
end
