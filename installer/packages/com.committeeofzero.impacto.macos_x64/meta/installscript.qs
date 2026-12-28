function Component() {
    component.loaded.connect(this, Component.prototype.setComponentVirtual);
}

Component.prototype.setComponentVirtual = function() {
    if (systemInfo.productType != "macos" || systemInfo.currentCpuArchitecture !== "x86_64") {
        component.setValue("Virtual", "true");

        installer?.recalculateAllComponents();
    }
}

Component.prototype.createOperations = function () {
    component.createOperations();
    moveBundle();
    prepConfigFilesMac();

    installer.setValue("RunProgram", "/usr/bin/open");
    installer.setValue("RunProgramArguments", "@TargetDir@/Impacto.app");
};

function removeQuarantine(path) {
  component.addOperation("Execute", "xattr", "-rd", "com.apple.quarantine", path);
}

function moveBundle() {
    component.addOperation("Mkdir", "@TargetDir@/Impacto.app");
    component.addOperation("CopyDirectory",
        "@TargetDir@/impacto/Impacto.app",
        "@TargetDir@/Impacto.app",
        "UNDOOPERATION", "",
    );
    component.registerPathForUninstallation("@TargetDir@/Impacto.app", true);
    removeQuarantine("@TargetDir@/Impacto.app");
    component.addOperation("Rmdir", "@TargetDir@/impacto/Impacto.app", "FORCE", "UNDOOPERATION", "");
}


function prepConfigFilesMac() {
    const productName = installer.value("Name");
    const publisher = installer.value("Publisher");

    // ~/Library/Application Support/Committee of Zero/Impacto
    const impactoDir = `${QDesktopServices.storageLocation(QDesktopServices.GenericDataLocation)}/${publisher}/${productName}`;

    const isConfigDirSameAsTargetDir = installer.value("TargetDir") === impactoDir;
    if (!isConfigDirSameAsTargetDir) component.addOperation("Mkdir", impactoDir);

    const gameSavesFolder = `${impactoDir}/saves`;
    component.addOperation("Mkdir", gameSavesFolder, "UNDOOPERATION", ""); // Leave saves on uninstall

    // Copy profiles to Data Dir and remove from install dir
    component.addOperation("Mkdir", "@TargetDirProfiles@");
    component.addOperation("CopyDirectory",
        "@TargetDir@/impacto/profiles",
        "@TargetDirProfiles@",
        "UNDOOPERATION", "",
    );
    component.addOperation("Rmdir",
        "@TargetDir@/impacto/profiles",
        "FORCE", "UNDOOPERATION", "",
    );
    component.registerPathForUninstallation("@TargetDirProfiles@");

    component.addOperation("Move", "@TargetDir@/impacto/basepaths.lua", impactoDir + "/basepaths.lua", "UNDOOPERATION", "");
    component.registerPathForUninstallation(impactoDir + "/basepaths.lua");
    component.addOperation("Move", "@TargetDir@/impacto/gamedefinitions.lua", impactoDir + "/gamedefinitions.lua", "UNDOOPERATION", "");
    component.registerPathForUninstallation(impactoDir + "/gamedefinitions.lua");
    component.addOperation("Rmdir", "@TargetDir@/impacto","FORCE",);

    // Update basepaths.lua with the platform/user provided paths
    component.addOperation("Replace", impactoDir + "/basepaths.lua", "\"./\"", `"${installer.value("TargetDir")}"`, "string");
    component.addOperation("Replace", impactoDir + "/basepaths.lua", "./gamedata", installer.value("TargetDirGamedata"), "string");
    component.addOperation("Replace", impactoDir + "/basepaths.lua", "./profiles", installer.value("TargetDirProfiles"), "string");
    component.addOperation("Replace", impactoDir + "/basepaths.lua", "./patches", installer.value("TargetDirPatches"), "string");
    component.addOperation("Replace", impactoDir + "/basepaths.lua", "./saves", gameSavesFolder, "string");
}
