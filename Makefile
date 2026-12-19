.NOTPARALLEL:
.PHONY: build debug run test lint check-lines smoke release clean
build:
	./build.sh release

debug:
	./build.sh debug

run: build
	open build/MiniCap.app

check-lines:
	find . -name .git -prune -o -path ./build -prune -o -type f -name '*.odin' \
	    -exec awk 'FNR == 81 { print FILENAME " exceeds 80 lines"; bad = 1 } END { exit bad }' {} +

lint: check-lines
	./build.sh lint

test: lint
	bash packaging/check-coverage-test.sh
	./build.sh test

smoke:
	./build.sh smoke
	build/MiniCapSmoke.app/Contents/MacOS/MiniCap

release: export MINICAP_SIGN_IDENTITY = -
release: test build
	./packaging/package.sh

clean:
	rm -rf build/MiniCap.app build/MiniCapDebug.app build/MiniCapSmoke.app build/toolchain build/dist
	rm -f build/tests
