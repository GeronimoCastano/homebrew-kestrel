class KestrelUi < Formula
  desc "Native UI framework for Kestrel"
  homepage "https://github.com/GeronimoCastano/kestrel-ui"
  url "https://github.com/GeronimoCastano/kestrel-ui/releases/download/v1.1.0/kestrel-ui-1.1.0.tar.gz"
  version "1.1.0"
  sha256 "dd692a06eb73dfe726e734e46505d6a5b0fc50be64ee256f155f7a3f0728a0d9"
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
