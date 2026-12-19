.NOTPARALLEL:
.PHONY: build debug run test smoke release clean
build:
	./build.sh release

debug:
	./build.sh debug

run: build
	open build/MiniCap.app

test:
	./build.sh test

smoke:
	./build.sh smoke
	build/MiniCapSmoke.app/Contents/MacOS/MiniCap

release: export MINICAP_SIGN_IDENTITY = -
release: test build
	./packaging/package.sh

clean:
	rm -rf build/MiniCap.app build/MiniCapDebug.app build/MiniCapSmoke.app build/toolchain build/dist
	rm -f build/native.o build/native.a build/tests
