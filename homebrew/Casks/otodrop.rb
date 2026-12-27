cask "otodrop" do
  version "1.2.1"
  sha256 "1ff1141ced3879cbcf7b07de56e18e12ef0e7c50d5e49c9ead45526371d8e79c"

  url "https://github.com/mcc311/otodrop/releases/download/v#{version}/OtoDrop.dmg"
  name "OtoDrop"
  desc "Menu bar app that saves online videos as MP3 or MP4"
  homepage "https://otodrop.mcc311.me/"

  depends_on macos: :sonoma

  app "OtoDrop.app"

  uninstall quit: "io.github.mcc311.otodrop"

  zap trash: [
    "~/Library/Application Support/OtoDrop",
    "~/Library/Preferences/io.github.mcc311.otodrop.plist",
  ]
end
