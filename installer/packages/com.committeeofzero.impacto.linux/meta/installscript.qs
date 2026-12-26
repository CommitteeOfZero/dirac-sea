function Component() {
    component.loaded.connect(this, Component.prototype.setComponentVirtual);
}

Component.prototype.setComponentVirtual = function () {
    if (systemInfo.kernelType != "linux") {
        component.setValue("Virtual", "true");

        installer?.recalculateAllComponents();

    }
}

Component.prototype.createOperations = function () {
    component.createOperations();
    prepConfigFilesLin();
    installer.setValue("RunProgram", "@TargetDir@/impacto/impacto");
};

function installUninstallerShortcut() {
    console.log("Installing Start Menu Uninstaller Shortcut...");
    // Defaults to $XDG_DATA_HOME/applications, which generally shows in start menus
    const uninstallerName = "Uninstall Impacto";
    const uninstallerDesktopEntryContents = [
        "Type=Application",
        "Terminal=false",
        `Exec="${installer.value("TargetDir")}/${installer.value("MaintenanceToolName")}"`,
        `Path=${installer.value("TargetDir")}`,
        `Name=${uninstallerName}`,
        "Comment=Uninstall Impacto",
        "NotShowIn=GNOME;KDE;XFCE;MATE;X-Cinnamon;Unity;Pantheon;LXDE;LXQt;",
        "Categories=Settings;PackageManager;"
    ].join("\n");
    component.addOperation("CreateDesktopEntry",
        `${uninstallerName}.desktop`,
        uninstallerDesktopEntryContents);
}


function prepConfigFilesLin() {
    const productName = installer.value("Name");
    const publisher = installer.value("Publisher");

    // ~/.config/Committee of Zero/Impacto
    const configDir = `${QDesktopServices.storageLocation(QDesktopServices.ConfigLocation)}/${publisher}/${productName}`;

    // ~/.local/share/Committee of Zero/Impacto
    const dataDir = `${QDesktopServices.storageLocation(QDesktopServices.GenericDataLocation)}/${publisher}/${productName}`;

    const isConfigDirSameAsTargetDir = installer.value("TargetDir") === configDir;

    if (!isConfigDirSameAsTargetDir) component.addOperation("Mkdir", configDir);

    const gameSavesFolder = `${dataDir}/saves`;
    component.addOperation("Mkdir", gameSavesFolder, "UNDOOPERATION", ""); // Leave saves on uninstall

    // Copy profiles to Data Dir and remove from install dir
    component.addOperation("Mkdir", "@TargetDirProfiles@");
    component.addOperation("CopyDirectory",
        "@TargetDir@/impacto/profiles",
        "@TargetDirProfiles@",
        "UNDOOPERATION", "",
    );
    component.registerPathForUninstallation("@TargetDirProfiles@");
    component.addOperation(
        "Execute",
        "rm",
        "-rf",
        installer.value("TargetDir") + "/impacto/profiles",
    );

    component.addOperation("Move", "@TargetDir@/impacto/basepaths.lua", configDir + "/basepaths.lua");
    component.addOperation("Move", "@TargetDir@/impacto/gamedefinitions.lua", configDir + "/gamedefinitions.lua");

    // Update basepaths.lua with the platform/user provided paths
    component.addOperation("Replace", configDir + "/basepaths.lua", "\"./\"", `"${installer.value("TargetDir")}"`, "string");
    component.addOperation("Replace", configDir + "/basepaths.lua", "./gamedata", installer.value("TargetDirGamedata"), "string");
    component.addOperation("Replace", configDir + "/basepaths.lua", "./profiles", installer.value("TargetDirProfiles"), "string");
    component.addOperation("Replace", configDir + "/basepaths.lua", "./patches", installer.value("TargetDirPatches"), "string");
    component.addOperation("Replace", configDir + "/basepaths.lua", "./saves", gameSavesFolder, "string");
}