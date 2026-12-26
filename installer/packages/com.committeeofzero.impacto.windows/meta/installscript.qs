function Component() {
    component.loaded.connect(this, Component.prototype.setComponentVirtual);
}

Component.prototype.setComponentVirtual = function () {
    if (systemInfo.productType != "windows") {
        component.setValue("Virtual", "true");

        installer?.recalculateAllComponents();

    }
}

Component.prototype.createOperations = function () {
    component.createOperations();
    prepConfigFilesWin();

    const organization = installer.value("Publisher");
    const application = installer.value("Name");
    const createStartMenuShortcut = installer.isInstaller()
        ? installer.value("CreateStartMenuShortcut") === "1"
        : installer.readGlobalConfig(organization, application, "CreateStartMenuShortcut", "1") === "1";

    if (createStartMenuShortcut) installUninstallerShortcut();

    installer.setValue("RunProgram", "@TargetDir@/impacto/impacto.exe");
};

function installUninstallerShortcut() {
    console.log("Installing Start Menu Uninstaller Shortcut...");
    component.addOperation("CreateShortcut",
        "@TargetDir@/@MaintenanceToolName@.exe",
        "@StartMenuDir@/Uninstall Impacto.lnk",
        "workingDirectory=@TargetDir@",
        "description=Launch the Impacto Updater/Uninstaller"
    );
}


function prepConfigFilesWin() {
    const productName = installer.value("Name");
    const publisher = installer.value("Publisher");


    const roaming = installer.fromNativeSeparators(QDesktopServices.storageLocation(QDesktopServices.AppDataLocation));
    const roamingSlash = roaming.lastIndexOf("/");

    const configDir = roaming.slice(0, roamingSlash) + `/${publisher}/${productName}`;
    const gameSavesFolder = QDesktopServices.storageLocation(QDesktopServices.DocumentsLocation) + `/My Games/${publisher}/${productName}`;

    const isConfigDirSameAsTargetDir = installer.toNativeSeparators(installer.value("TargetDir")) === installer.toNativeSeparators(configDir);

    if (!isConfigDirSameAsTargetDir) component.addOperation("Mkdir", configDir);

    component.addOperation("Mkdir", gameSavesFolder, "UNDOOPERATION", ""); // Leave saves on uninstall

    // Copy profiles to LocalAppData and remove from install dir
    component.addOperation("Mkdir", "@TargetDirProfiles@");
    component.addOperation("CopyDirectory",
        "@TargetDir@/impacto/profiles",
        "@TargetDirProfiles@",
        "UNDOOPERATION", "",
    );
    component.registerPathForUninstallation(installer.fromNativeSeparators(installer.value("TargetDirProfiles")));
    component.addOperation(
        "Execute",
        "cmd",
        "/c",
        "rmdir",
        "/s",
        "/q",
        installer.toNativeSeparators(installer.value("TargetDir") + "\\impacto\\profiles"),
    );

    component.addOperation("Move", "@TargetDir@/impacto/basepaths.lua", configDir + "/basepaths.lua");
    component.addOperation("Move", "@TargetDir@/impacto/gamedefinitions.lua", configDir + "/gamedefinitions.lua");

    // Update basepaths.lua with the platform/user provided paths
    component.addOperation("Replace", configDir + "/basepaths.lua", "\"./\"", `"${installer.fromNativeSeparators(installer.value("TargetDir"))}"`, "string");
    component.addOperation("Replace", configDir + "/basepaths.lua", "./gamedata", installer.fromNativeSeparators(installer.value("TargetDirGamedata")), "string");
    component.addOperation("Replace", configDir + "/basepaths.lua", "./profiles", installer.fromNativeSeparators(installer.value("TargetDirProfiles")), "string");
    component.addOperation("Replace", configDir + "/basepaths.lua", "./patches", installer.fromNativeSeparators(installer.value("TargetDirPatches")), "string");
    component.addOperation("Replace", configDir + "/basepaths.lua", "./saves", installer.fromNativeSeparators(gameSavesFolder), "string");
}