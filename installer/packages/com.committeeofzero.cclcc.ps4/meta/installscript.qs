const gameName = "CHAOS;CHILD Love Chu☆Chu!! (PS4)";
const shortAppName = "cclcc.ps4";
const shortName = "cclcc";
const assetComponentName = "com.committeeofzero.cclcc.ps4.assets";

function Component() {}

Component.prototype.createOperations = function () {
    component.createOperations();

    if (installer.value("Platform") !== "desktop") {
        return;
    }

    const assetComponent = installer.componentByName(assetComponentName);
    if (!componentIsSelectedForInstallation(assetComponent, shortName)) {
        return;
    }

    const organization = installer.value("Publisher");
    const application = installer.value("Name");
    const createStartMenuShortcut = installer.isInstaller()
        ? installer.value("CreateStartMenuShortcut") === "1"
        : installer.readGlobalConfig(organization, application, "CreateStartMenuShortcut", "1") === "1";
    const createDesktopShortcut = installer.isInstaller()
        ? installer.value("CreateDesktopShortcut") === "1"
        : installer.readGlobalConfig(organization, application, "CreateDesktopShortcut", "1") === "1";

    const shortcutsDir = getShortcutsDir();
    createShortcut(shortcutsDir);

    if (createStartMenuShortcut) {
        installStartMenuShortcut(shortcutsDir);
    }
    if (createDesktopShortcut) {
        installDesktopShortcut(shortcutsDir);
    }
};

function getDefaultMacTargetDir() {
    const organization = installer.value("Publisher");
    const applicationsDir = installer.value("ApplicationsDirUser");
    const absoluteApplicationsDir = applicationsDir.startsWith("/")
        ? applicationsDir
        : `${installer.value("HomeDir")}/${applicationsDir}`;
    return `${absoluteApplicationsDir}/${organization}`;
}

function getShortcutsDir() {
    if (systemInfo.productType === "macos") {
        const organization = installer.value("Publisher");
        const application = installer.value("Name");
        if (installer.value("TargetDir") === getDefaultMacTargetDir()) {
            return `${QDesktopServices.storageLocation(QDesktopServices.GenericDataLocation)}/${organization}/${application}/shortcuts`;
        }
    }
    return `${installer.value("TargetDir")}/shortcuts`;
}

function createShortcut(shortcutsDir) {
    console.log(`Creating shortcut for ${gameName} at ${shortcutsDir}`);
    component.addOperation("Mkdir", shortcutsDir, "UNDOOPERATION", "");
    switch (systemInfo.productType) {
        case "windows":
            createShortcutWindows(shortcutsDir);
            break;
        case "macos":
            createShortcutMac(shortcutsDir);
            break;
        default:
            createShortcutLinux(shortcutsDir);
            break;
    }
}

function createShortcutWindows(destFolder) {
    component.addOperation("CreateShortcut",
        "@TargetDir@/impacto/impacto.exe",
        `${destFolder}/${gameName}.lnk`,
        `-g ${shortName}`,
        "workingDirectory=@TargetDir@/impacto",
        `iconPath=@TargetDir@/impacto/resources/${shortName}/icondata/icon.ico`,
        `description=Launch ${gameName}`);
}

function createShortcutLinux(destFolder) {
    const targetDir = installer.value("TargetDir");
    const maintenanceTool = `${targetDir}/${installer.value("MaintenanceToolName")}`;
    const desktopEntryContents = [
        "Type=Application",
        "Terminal=false",
        `Exec="${targetDir}/impacto/impacto" -g ${shortName}`,
        `Path=${targetDir}/impacto`,
        `Name=${gameName}`,
        `Comment=Launch ${gameName}`,
        `Icon=${targetDir}/impacto/resources/${shortName}/icondata/icon.png`,
        "Categories=Game;",
        "Actions=Manage;",
        "",
        "[Desktop Action Manage]",
        "Name=Manage / Uninstall",
        `Exec="${maintenanceTool}"`,
    ].join("\n");
    component.addOperation("CreateDesktopEntry",
        `${destFolder}/${gameName}.desktop`,
        desktopEntryContents);
}

function createShortcutMac(destFolder) {
    const launcherApp = `${destFolder}/${gameName}.app`;
    const launcherBin = `${launcherApp}/Contents/MacOS`;
    const launcherRes = `${launcherApp}/Contents/Resources`;

    component.addOperation("Mkdir", launcherApp, "UNDOOPERATION", "");
    component.addOperation("Mkdir", launcherBin, "UNDOOPERATION", "");
    component.addOperation("Mkdir", launcherRes, "UNDOOPERATION", "");
    component.registerPathForUninstallation(launcherApp, true);

    const iconPath = `${installer.value("TargetDir")}/Impacto.app/Contents/Resources/resources/${shortName}/icondata/icon.icns`;
    const icnsPath = `${launcherRes}/AppIcon.icns`;

    const infoPlist =
        '<?xml version="1.0" encoding="UTF-8"?>\n' +
        '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n' +
        '<plist version="1.0">\n<dict>\n' +
        `  <key>CFBundleExecutable</key><string>${gameName}</string>\n` +
        `  <key>CFBundleIdentifier</key><string>com.committeeofzero.${shortAppName}</string>\n` +
        `  <key>CFBundleName</key><string>${gameName}</string>\n` +
        '  <key>CFBundlePackageType</key><string>APPL</string>\n' +
        '  <key>LSApplicationCategoryType</key><string>public.app-category.games</string>\n' +
        '  <key>CFBundleShortVersionString</key><string>1.0</string>\n' +
        '  <key>CFBundleIconFile</key><string>AppIcon</string>\n' +
        '  <key>LSSupportsGameMode</key><true/>\n' +
        '</dict>\n</plist>\n';

    const infoPlistPath = `${launcherApp}/Contents/Info.plist`;
    if (installer.fileExists(infoPlistPath)) {
        component.addOperation("Delete", infoPlistPath, "UNDOOPERATION", "");
    }
    component.addOperation("AppendFile", infoPlistPath, infoPlist, "UNDOOPERATION", "");

    const script = '#!/bin/bash\n' +
        `exec /usr/bin/open "@TargetDir@/Impacto.app" --args -g ${shortName}\n`;

    const launcherExecutable = `${launcherBin}/${gameName}`;
    if (installer.fileExists(launcherExecutable)) {
        component.addOperation("Delete", launcherExecutable, "UNDOOPERATION", "");
    }
    component.addOperation("AppendFile", launcherExecutable, script, "UNDOOPERATION", "");
    component.addOperation("Execute", "chmod", "+x", launcherExecutable);
    component.addOperation("Copy", iconPath, icnsPath, "UNDOOPERATION", "");
    // "final touch" to update icon
    component.addOperation("Execute", "touch", launcherApp);

    removeQuarantine(launcherApp);
}

function copyShortcut(shortcutsDir, destFolder) {
    switch (systemInfo.productType) {
        case "windows":
            component.addOperation("Copy",
                `${shortcutsDir}/${gameName}.lnk`,
                `${destFolder}/${gameName}.lnk`);
            break;
        case "macos": {
            const src = `${shortcutsDir}/${gameName}.app`;
            const dst = `${destFolder}/${gameName}.app`;
            component.addOperation("Mkdir", dst, "UNDOOPERATION", "");
            component.addOperation("CopyDirectory", src, dst, "UNDOOPERATION", "");
            component.registerPathForUninstallation(dst, true);
            component.addOperation("Execute", "touch", dst);
            removeQuarantine(dst);
            break;
        }
        default:
            component.addOperation("Copy",
                `${shortcutsDir}/${gameName}.desktop`,
                `${destFolder}/${gameName}.desktop`);
            break;
    }
}

function removeQuarantine(path) {
    component.addOperation("Execute", "xattr", "-rd", "com.apple.quarantine", path);
}

function componentIsSelectedForInstallation(assetComponent, gameDataDirectory) {
    const gameDataPath = installer.toNativeSeparators(
        `${installer.value("TargetDirGamedata")}/${gameDataDirectory}`,
    );

    if (installer.isUpdater()) {
        return installer.fileExists(gameDataPath);
    }
    if (!assetComponent) return false;
    if (assetComponent.uninstallationRequested()) return false;

    return (
        assetComponent.isInstalled() ||
        assetComponent.installationRequested() ||
        (installer.isPackageManager() && installer.fileExists(gameDataPath))
    );
}

function installStartMenuShortcut(shortcutsDir) {
    console.log("Installing Start Menu Shortcut...");
    switch (systemInfo.productType) {
        case "windows":
            copyShortcut(shortcutsDir, "@StartMenuDir@");
            break;
        case "macos": {
            const applicationsDir = getDefaultMacTargetDir();
            component.addOperation("Mkdir", applicationsDir, "UNDOOPERATION", "");
            copyShortcut(shortcutsDir, applicationsDir);
            break;
        }
        default: {
            const applicationsDir = `${QDesktopServices.storageLocation(QDesktopServices.GenericDataLocation)}/applications`;
            component.addOperation("Mkdir", applicationsDir, "UNDOOPERATION", "");
            copyShortcut(shortcutsDir, applicationsDir);
            break;
        }
    }
}

function createAppBundleAlias(shortcutsDir, destFolder) {
    const legacyAppPath = `${destFolder}/${gameName}.app`;
    if (installer.fileExists(legacyAppPath)) {
        component.addOperation("Rmdir", legacyAppPath, "FORCE", "UNDOOPERATION", "");
    }
    const originalPath = installer.toNativeSeparators(`${shortcutsDir}/${gameName}.app`);
    const targetPath = `${destFolder}/${gameName}`;
    component.addOperation("Execute", "ln", "-sfn", originalPath, targetPath);
    component.registerPathForUninstallation(targetPath);
}

function installDesktopShortcut(shortcutsDir) {
    console.log("Installing Desktop Shortcut...");
    switch (systemInfo.productType) {
        case "windows":
            copyShortcut(shortcutsDir, "@DesktopDir@");
            break;
        case "macos": {
            const desktopDir = QDesktopServices.storageLocation(QDesktopServices.DesktopLocation);
            if (installer.fileExists(desktopDir)) {
                createAppBundleAlias(shortcutsDir, desktopDir);
            }
            break;
        }
        default: {
            const desktopDir = QDesktopServices.storageLocation(QDesktopServices.DesktopLocation);
            if (installer.fileExists(desktopDir)) {
                copyShortcut(shortcutsDir, desktopDir);
            }
            break;
        }
    }
}
