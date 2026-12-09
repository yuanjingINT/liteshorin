# Maintainer: yuanjingINT <yuanjingINT@users.noreply.github.com>
pkgname=liteshorin
pkgver=0.1.0
pkgrel=1
pkgdesc="TUI 记录 SHORiN-KiWATA 对 Linux 中文社区的功绩：GitHub 贡献日历 + 项目动态 + 3D 名字动画"
arch=('x86_64')
url="https://github.com/yuanjingINT/shorin-tui"
license=('MIT')
makedepends=('cargo')
options=('!strip')
source=()
noextract=()

build() {
  # $srcdir 就是项目里的 src/，源码已就位，只需补 Cargo 文件
  cp "$startdir/Cargo.toml" "$startdir/Cargo.lock" "$srcdir/"
  cd "$srcdir"
  cargo build --release --locked --offline
}

package() {
  install -Dm755 "$srcdir/target/release/shorin-tui" "$pkgdir/usr/bin/liteshorin"
  install -Dm644 "$startdir/README.md" "$pkgdir/usr/share/doc/liteshorin/README.md"
  install -Dm644 "$startdir/LICENSE" "$pkgdir/usr/share/licenses/liteshorin/LICENSE"
}