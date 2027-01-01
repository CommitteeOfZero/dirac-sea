# Dirac Sea
Terminal to realboot impacto

## Prerequisites
To build, ensure you have required dependencies:

**Windows:**
- MSVC Compiler/Visual Studio 2022+
- Python 3.12
- git

**Linux:**
- git
- Python 3.12  
- GCC (tested with 13)
- build-essential
- ninja
- CMake
- (other C++ build deps may be needed)
- [QT Development Dependencies](https://doc.qt.io/qt-6/linux-requirements.html)

Ubuntu Dependencies Install:
```
sudo apt install \
    libfontconfig1-dev \
    libfreetype-dev \
    libgtk-3-dev \
    libx11-dev \
    libx11-xcb-dev \
    libxcb-cursor-dev \
    libxcb-glx0-dev \
    libxcb-icccm4-dev \
    libxcb-image0-dev \
    libxcb-keysyms1-dev \
    libxcb-randr0-dev \
    libxcb-render-util0-dev \
    libxcb-shape0-dev \
    libxcb-shm0-dev \
    libxcb-sync-dev \
    libxcb-util-dev \
    libxcb-xfixes0-dev \
    libxcb-xkb-dev \
    libxcb1-dev \
    libxext-dev \
    libxfixes-dev \
    libxi-dev \
    libxkbcommon-dev \
    libxkbcommon-x11-dev \
    libxrender-dev \
    build-essential \
    ninja-build \
    cmake
```

## Build instructions:

- Open a terminal  
  - (Windows will require a VS Developer Command Prompt or an IDE terminal configured wth MSVC build tools)

- run `python3 scripts/build.py` to build QT, IFW, and the Installer for your platform  
  - For much faster builds, download the IFW artifact for your platform from CI and build with --stage installer
  - (You can check --help flags for additional options)


Updating a Package:
- Edit the package.xml within a package inside `installer/packages/<package_name>/meta`, with the new url, version number, dates, etc.
- Run `python3 scripts/build.py --stage installer` to build a new installer and update the repository files
- Commit and push/PR changes to the installer branch.
- Use the Github Actions UI to run the build the workflow and create a release, or beta release.