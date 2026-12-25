# Dev + build environment for the Blood port of Minecraft.
#
#   nix develop            # enter the shell (blood, clang, lld, git)
#   nix develop -c blood --version
#   nix develop -c blood test    # run from the repo root
#
# The `blood` package below is the official v0.0.23 linux-x86_64 release
# archive (binary + precompiled std-store kept together), verified by hash.
# Blood is pre-alpha: bump the version deliberately and re-run the tests --
# releases drop backward compatibility (each ships an api-diff.txt).
# nixpkgs is pinned by rev so the closure is reproducible.
#
# The ffiFarm below is the setup the PoC package proved (see PoC/flake.nix):
# the main package depends on pkg/ui, whose Linux backend compiles C against
# system headers, and Blood 0.0.23 confines external allow_ffi packages to
# headers inside the package root or whitelisted system roots -- which NixOS
# does not have. The farm holds real copies of every header pkg/ui compiles
# against plus the shared libraries they link, and BLOOD_CC points at the
# farm's clang wrapper so Blood trusts its include/lib dirs as system roots.

{
  description = "minecraft-blood: a Blood port of Minecraft";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/b6018f87da91d19d0ab4cf979885689b469cdd41";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };

      blood = pkgs.stdenvNoCC.mkDerivation {
        pname = "blood";
        version = "0.0.23";
        src = pkgs.fetchurl {
          url = "https://github.com/anomalyco/blood/releases/download/v0.0.23/blood-0.0.23-linux-x86_64.tar.gz";
          sha256 = "sha256-Irx7SJZgffwNadq5HbVEFrlDZ7gWRud9EgVPaChm7Jo=";
        };
        dontUnpack = true;
        installPhase = ''
          runHook preInstall
          mkdir -p $out/bin
          tar -xzf $src -C $out
          ln -s $out/blood $out/bin/blood
          runHook postInstall
        '';
        meta = {
          description = "Blood systems language toolchain (v0.0.23 release)";
          homepage = "https://github.com/anomalyco/blood";
          platforms = [ "x86_64-linux" ];
        };
      };

      # wgpu-native v29: pkg/ui's GPU backend (Vulkan on Linux). Prebuilt
      # release zip with webgpu.h/wgpu.h headers and libwgpu_native.so.
      wgpuNative = pkgs.fetchurl {
        url = "https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-x86_64-release.zip";
        sha256 = "sha256-laTZDAcQBamNA+qzSL6qawfhbrANHc25+DSPdeuX7Fo=";
      };

      vulkanLoader = pkgs."vulkan-loader";

      ffiFarm = pkgs.runCommand "blood-ffi-farm" {
        nativeBuildInputs = [ pkgs.unzip ];
      } ''
        mkdir -p $out/bin $out/include $out/lib/clang/include $out/lib

        # Real copies, not symlinks (Blood canonicalizes through symlinks).
        cp -rL --no-preserve=mode ${pkgs.glibc.dev}/include/. $out/include/
        cp -rL --no-preserve=mode ${pkgs.linuxHeaders}/include/. $out/include/
        cp -rL --no-preserve=mode ${pkgs.clang}/resource-root/include/. $out/lib/clang/include/
        # glibc's limits.h ends with #include_next <limits.h>; in our search
        # order (-isystem farm dirs before the compiler resource dir) that
        # lands on clang's resource limits.h. From there, clang's own
        # include_next - and even its __has_include_next(<limits.h>)
        # existence probe, which clang still records in the depfile - reach
        # the nix clang wrapper's baked-in glibc -isystem and put
        # /nix/store headers into the depfile; Blood's confinement refuses
        # those. Neutralize both in the farm's copy (probes become 0, the
        # directive lines are dropped, #if/#endif stay balanced) so the
        # chain ends inside the farm; both headers still define their own
        # constants.
        sed -i 's/__has_include_next(<limits.h>)/0/g; /^[[:space:]]*#[[:space:]]*include_next/d' $out/lib/clang/include/limits.h
        cp -rL --no-preserve=mode ${pkgs.wayland.dev}/include/. $out/include/
        cp -rL --no-preserve=mode ${pkgs.libxkbcommon.dev}/include/. $out/include/
        cp -rL --no-preserve=mode ${pkgs.freetype.dev}/include/. $out/include/
        cp -rL --no-preserve=mode ${pkgs.harfbuzz.dev}/include/. $out/include/
        mkdir -p $out/include/harfbuzz
        cp -rL --no-preserve=mode ${pkgs.harfbuzz.dev}/include/. $out/include/harfbuzz/
        cp -rL --no-preserve=mode ${pkgs.fontconfig.dev}/include/. $out/include/
        cp -rL --no-preserve=mode ${pkgs.libxcb.dev}/include/. $out/include/
        # randr.h would make pkg/ui link -lxcb-randr, which nixpkgs does not
        # ship (the randr symbols live in libxcb.so.1).
        rm -f $out/include/xcb/randr.h
        cp -rL --no-preserve=mode ${pkgs.dbus.dev}/include/. $out/include/
        # Flatten dbus-1.0/ so <dbus/dbus.h> resolves from the farm root.
        cp -rL --no-preserve=mode ${pkgs.dbus.dev}/include/dbus-1.0/. $out/include/
        # dbus's generated arch header lives in the lib output, not dev.
        cp -rL --no-preserve=mode ${pkgs.lib.getLib pkgs.dbus}/lib/dbus-1.0/include/dbus/. $out/include/dbus/
        cp -rL --no-preserve=mode ${pkgs.lib.getLib pkgs.dbus}/lib/dbus-1.0/include/dbus/. $out/include/dbus-1.0/dbus/

        # wgpu-native headers + the shared library itself.
        unzip -q ${wgpuNative} -d $out/wgpu
        cp -rL --no-preserve=mode $out/wgpu/include/webgpu $out/include/
        cp -L --no-preserve=mode $out/wgpu/lib/libwgpu_native.so $out/lib/
        rm -rf $out/wgpu

        # Direct link targets. Transitive deps resolve on their own: nixpkgs
        # libraries carry RUN_PATH to their dependencies.
        for d in ${pkgs.lib.getLib pkgs.wayland} ${pkgs.wayland.dev} ${pkgs.lib.getLib pkgs.libxkbcommon} ${pkgs.libxkbcommon.dev} ${pkgs.lib.getLib pkgs.freetype} ${pkgs.freetype.dev} ${pkgs.lib.getLib pkgs.harfbuzz} ${pkgs.harfbuzz.dev} ${pkgs.lib.getLib pkgs.fontconfig} ${pkgs.fontconfig.dev} ${pkgs.lib.getLib pkgs.libxcb} ${pkgs.libxcb.dev} ${pkgs.lib.getLib pkgs.dbus} ${pkgs.dbus.dev} ${pkgs.lib.getLib vulkanLoader} ${vulkanLoader.dev} ${pkgs.stdenv.cc.cc.lib}; do
          for f in $d/lib/*.so $d/lib/*.so.*; do
            if [ -e "$f" ]; then ln -sfn "$f" "$out/lib/$(basename "$f")"; fi
          done
        done

        # The compiler wrapper Blood invokes (BLOOD_CC).
        {
          printf "%s\n" "#!${pkgs.bash}/bin/bash"
          printf "%s\n" "export NIX_CFLAGS_COMPILE_BEFORE_x86_64_unknown_linux_gnu=\"-isystem $out/include -isystem $out/include/freetype2 -isystem $out/include/harfbuzz \$NIX_CFLAGS_COMPILE_BEFORE_x86_64_unknown_linux_gnu\""
          printf "%s\n" "export NIX_CFLAGS_COMPILE_x86_64_unknown_linux_gnu=\"-resource-dir $out/lib/clang \$NIX_CFLAGS_COMPILE_x86_64_unknown_linux_gnu\""
          printf "%s\n" "export NIX_LDFLAGS_x86_64_unknown_linux_gnu=\"-L$out/lib -rpath,$out/lib \$NIX_LDFLAGS_x86_64_unknown_linux_gnu\""
          # Drop -fno-gnu-inline-asm before exec: pkg/ui's UI_LINUX_DEP_LIB emits
          # .deplibs records through a plain __asm__ string, which clang rejects
          # under that flag (upstream anomalyco/blood issue #229, still open).
          # Blood's depfile confinement post-check still validates every header
          # the compile touches, so only the asm exfil guard is lost.
          printf "%s\n" "args=()"
          printf "%s\n" "for a in \"\$@\"; do if [ \"\$a\" != \"-fno-gnu-inline-asm\" ]; then args+=(\"\$a\"); fi; done"
          printf "%s\n" "exec ${pkgs.clang}/bin/clang \"\''${args[@]}\""
        } > $out/bin/clang
        chmod +x $out/bin/clang

        # Self-check: everything pkg/ui compiles/links against must be here.
        need() { if [ ! -e "$1" ]; then echo "farm: missing $1" >&2; exit 1; fi }
        need $out/bin/clang
        need $out/include/stdio.h
        need $out/include/bits/libc-header-start.h
        need $out/include/linux/types.h
        need $out/lib/clang/include/stddef.h
        need $out/include/freetype2/ft2build.h
        need $out/include/xkbcommon/xkbcommon.h
        need $out/include/fontconfig/fontconfig.h
        need $out/include/xcb/xcb.h
        need $out/include/dbus/dbus-arch-deps.h
        need $out/include/webgpu/webgpu.h
        need $out/lib/libwgpu_native.so
        need $out/lib/libwayland-client.so
        need $out/lib/libxkbcommon.so
        need $out/lib/libfreetype.so
        need $out/lib/libharfbuzz.so
        need $out/lib/libfontconfig.so
        need $out/lib/libxcb.so
        need $out/lib/libdbus-1.so
        need $out/lib/libvulkan.so.1
        if [ ! -f $out/include/wayland-client.h ] && [ ! -f $out/include/wayland/wayland-client.h ]; then
          echo "farm: no wayland-client.h" >&2
          exit 1
        fi
        if [ ! -f $out/include/hb.h ] && [ ! -f $out/include/harfbuzz/hb.h ]; then
          echo "farm: no hb.h" >&2
          exit 1
        fi
        if [ ! -f $out/include/dbus/dbus.h ] && [ ! -f $out/include/dbus-1.0/dbus/dbus.h ]; then
          echo "farm: no dbus.h" >&2
          exit 1
        fi
        export LD_LIBRARY_PATH=$out/lib
        for lib in $out/lib/libwgpu_native.so $out/lib/libwayland-client.so; do
          if ldd "$lib" 2>&1 | grep -q "not found"; then
            echo "farm: unresolved deps for $lib" >&2
            ldd "$lib" >&2
            exit 1
          fi
        done
      '';
    in {
      packages.${system} = {
        blood = blood;
        default = blood;
        ffi-farm = ffiFarm;
      };

      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [ blood clang lld git ];
        shellHook = ''
          export BLOOD_CC="${ffiFarm}/bin/clang"
          export LD_LIBRARY_PATH="${ffiFarm}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        '';
      };
    };
}
