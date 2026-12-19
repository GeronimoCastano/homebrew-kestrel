class KestrelUi < Formula
  desc "Native UI framework for Kestrel"
  homepage "https://github.com/GeronimoCastano/kestrel-ui"
  url "https://github.com/GeronimoCastano/kestrel-ui/releases/download/v1.0.0/kestrel-ui-1.0.0.tar.gz"
  version "1.0.0"
  sha256 "773e62e8d14c8713e67552e8cbd6d033da9970e3a2e0a01a3b991f3076cef99c"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on "cmake" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "freetype"
  depends_on "fribidi"
  depends_on "harfbuzz"
  depends_on "libunibreak"
  depends_on "sdl3"
  depends_on "sqlite"

  uses_from_macos "curl"

  def install
    system "cmake", "-S", ".", "-B", "build", "-G", "Ninja",
      "-DCMAKE_BUILD_TYPE=Release", *std_cmake_args
    system "cmake", "--build", "build", "--target", "kui"
    system "cmake", "--install", "build"
  end

  test do
    assert_path_exists lib/"libkui.a"
    assert_path_exists share/"kestrel-ui/kui/app.kes"
  end
end
