:: Build script for adbwinapi

:: newer platform-tools-"%GIT_TAG%" are not tagged in AOSP
:: sync this with https://github.com/nmeum/android-tools project
set "ANDROID_TOOLS_VERSION=37.0.1"
set "GIT_BRANCH=android-17.0.0_r2"
set "SOURCE_DIR=development"
set "BUILD_ARCH=%~1"

if not exist "%cd%\%SOURCE_DIR%\" (
git clone ^
--depth=1 ^
--branch "%GIT_BRANCH%" ^
https://android.googlesource.com/platform/development.git ^
"%SOURCE_DIR%"
if errorlevel 1 exit /b 1

git apply ^
--directory="%SOURCE_DIR%" ^
0001-adbwinusb-fix-build.patch
if errorlevel 1 exit /b 1
)

if "%BUILD_ARCH%" == "" (
set "BUILD_ARCH=x64"
)

(
echo Upstream repository: https://android.googlesource.com/platform/development
echo android-tools version: %ANDROID_TOOLS_VERSION%
echo Upstream ref: %GIT_BRANCH%
echo Upstream commit:
git -C "%SOURCE_DIR%" rev-parse HEAD
) > upstream-build-info.txt
if errorlevel 1 exit /b 1

copy /Y CMakeLists.txt "%SOURCE_DIR%\CMakeLists.txt"
if errorlevel 1 exit /b 1

cmake ^
-G "Visual Studio 18 2026" ^
-A "%BUILD_ARCH%" ^
-B "build-%BUILD_ARCH%" ^
-S "%SOURCE_DIR%"
if errorlevel 1 exit /b 1

cmake ^
--build "build-%BUILD_ARCH%" ^
--config Release
if errorlevel 1 exit /b 1

7z a ^
-tzip "adbwinapi_sources.zip" ^
"%SOURCE_DIR%\host\windows\usb"
if errorlevel 1 exit /b 1
