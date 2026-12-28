const targetDirectoriesValidationState = {
    Impacto: false,
    Gamedata: false,
    Patches: false,
    Profiles: false,
};

const targetChooserImpactoCallback = () => Component.prototype.chooseTarget("targetDirectoryImpacto", "TargetDir", "DynamicTargetWidget");
const targetChooserGamedataCallback = () => Component.prototype.chooseTarget("targetDirectoryGamedata", "TargetDirGamedata", "DynamicTargetWidget");
const targetChooserPatchesCallback = () => Component.prototype.chooseTarget("targetDirectoryPatches", "TargetDirPatches", "DynamicTargetWidget");
const targetChooserProfilesCallback = () => Component.prototype.chooseTarget("targetDirectoryProfiles", "TargetDirProfiles", "DynamicTargetWidget");

const targetChooserImpactoMobileCallback = () => Component.prototype.chooseTarget("targetDirectoryImpacto", "TargetDir", "DynamicTargetWidgetMobile");

function Component() {
    component.ifwVersion = installer.value("FrameworkVersion");
    installer.installationStarted.connect(this, Component.prototype.onInstallationStarted);

    installer?.setCheckAvailableSpace(false);

    installer.wizardPageInsertionRequested.connect(this, Component.prototype.onWizardPageInsertionRequested);
    installer.wizardPageRemovalRequested.connect(this, Component.prototype.onWizardPageRemovalRequested);

    // Select platform to install on
    installer.setValue("Platform", "desktop");

    if (!installer.isInstaller()) return;

    if (installer.addWizardPage(component, "PlatformSelection", QInstaller.ComponentSelection)) {
        const widget = gui.pageWidgetByObjectName("DynamicPlatformSelection");

        widget.platformDesktop.setChecked(true);
        widget.platformAndroid.toggled.connect(this, checked => {
            if (checked) {
                installer.setValue("Platform", "android");
            }
        });
        widget.platformDesktop.toggled.connect(this, checked => {
            if (checked) {
                installer.setValue("Platform", "desktop");
            }
        });
        widget.platformSwitch.toggled.connect(this, checked => {
            if (checked) {
                installer.setValue("Platform", "switch");
            }
        });
        const page = gui.pageByObjectName("DynamicPlatformSelection");
        page.entered.connect(EnteredPlatformSelection);
        page.left.connect(LeftPlatformSelection);
    }
}

function EnteredPlatformSelection() {
    const widget = gui.pageWidgetByObjectName("DynamicPlatformSelection");
    widget.platformAndroid.setVisible(!!installer.componentByName("com.committeeofzero.impacto.android"));
    widget.platformSwitch.setVisible(!!installer.componentByName("com.committeeofzero.impacto.switch"));
    installer.setValue("Platform", "desktop");
}

Component.prototype.createOperations = function () {
    component.createOperations();

    if (installer.value("Platform") !== "desktop") {
        return;
    }

    if (systemInfo.productType == "macos") {
        const extractedDataPath = installer.versionMatches(component.ifwVersion, "<4.8.0")
            ? "@TargetDir@"
            : "@TargetDir@/tmpMaintenanceToolApp";
        component.addOperation("Copy",
            `${extractedDataPath}/maintenanceToolUpdater`,
            "@TargetDir@/maintenanceToolUpdater");
    }

    const organization = installer.value("Publisher");
    const application = installer.value("Name");
    const targetDir = installer.value("TargetDir");
    const maintenanceToolName = installer.value("MaintenanceToolName");

    let maintenanceToolPath = `${targetDir}/${maintenanceToolName}`;
    if (systemInfo.productType === "windows") {
        maintenanceToolPath += ".exe";
    } else if (systemInfo.productType === "macos") {
        maintenanceToolPath += ".app";
    }

    component.addOperation("GlobalConfig", organization, application,
        "MaintenanceToolPath", maintenanceToolPath, "UNDOOPERATION",
        "");

    const createStartMenuShortcut = installer.isInstaller()
        ? installer.value("CreateStartMenuShortcut") === "1"
        : installer.readGlobalConfig(organization, application, "CreateStartMenuShortcut", "1") === "1";
    const createDesktopShortcut = installer.isInstaller()
        ? installer.value("CreateDesktopShortcut") === "1"
        : installer.readGlobalConfig(organization, application, "CreateDesktopShortcut", "1") === "1";
    component.addOperation("GlobalConfig", organization, application,
        "CreateStartMenuShortcut", createStartMenuShortcut ? "1" : "0", "UNDOOPERATION", "");
    component.addOperation("GlobalConfig", organization, application,
        "CreateDesktopShortcut", createDesktopShortcut ? "1" : "0", "UNDOOPERATION", "");
}

// Update the updater executable
Component.prototype.onInstallationStarted = function () {
    if (component.updateRequested() || component.installationRequested()) {
        if (installer.value("Platform") !== "desktop") {
            return;
        }

        let updateResourceFilePath = installer.value("TargetDir");
        if (systemInfo.productType == "windows") {
            component.installerbaseBinaryPath = "@TargetDir@/installerbase.exe";
        } else if (systemInfo.kernelType == "linux") {
            component.installerbaseBinaryPath = "@TargetDir@/installerbase";
        } else if (systemInfo.productType == "macos") {
            const maintenanceToolName = installer.value("MaintenanceToolName");
            updateResourceFilePath += "/tmpMaintenanceToolApp";
            component.installerbaseBinaryPath = `@TargetDir@/tmpMaintenanceToolApp/${maintenanceToolName}.app`;
        }
        installer.setInstallerBaseBinary(component.installerbaseBinaryPath);

        updateResourceFilePath += "/update.rcc";
        installer.setValue("DefaultResourceReplacement", updateResourceFilePath);
    }
}

Component.prototype.createOperationsForArchive = function (archive) {
    if (installer.value("Platform") !== "desktop") {
        return;
    }

    if (!archive.endsWith(`${GetTargetPlatformComponent()}.7z`)) {
        return;
    }

    // IFW versions 4.8.1 onwards supports extracting the maintenance tool to a folder.
    // It is a good practice to extract the maintenance tool to a folder in macOs, so
    // it won't interfere the current running maintenance tool. As the last step of the
    // installation, IFW will move the maintenance tool to the root of the installation.
    // Windows is using deferred update for the maintenance tool, and Linux inode.
    if (installer.versionMatches(component.ifwVersion, "<4.8.0") || (installer.value("os") != "mac"))
        component.createOperationsForArchive(archive);
    else
        component.addOperation("Extract", archive, "@TargetDir@/tmpMaintenanceToolApp");
}

function UpdatePlatformSelection(platform) {
    const componentSuffixes = ["windows", "macos_x64", "macos_arm64", "linux", "android", "switch"];
    const impactoGroup = "com.committeeofzero.impacto";
    const componentSuffix = GetTargetPlatformComponent();
    const platformComponentName = impactoGroup + "." + componentSuffix;
    for (const suffix of componentSuffixes) {
        const componentName = impactoGroup + "." + suffix;
        const componentWidget = installer.componentByName(componentName);
        if (componentWidget) {
            componentWidget.enabled = true;
            if (componentName === platformComponentName) {
                console.log(`selected component ${platformComponentName}`);
                installer.selectComponent(platformComponentName);
            } else {
                console.log("deselecting " + componentName);
                installer.deselectComponent(componentName);
            }
            componentWidget.enabled = false;
        }
    }

    const chlccPs3Widget = installer.componentByName("com.committeeofzero.chlcc.ps3");
    const cclccPs4Widget = installer.componentByName("com.committeeofzero.cclcc.ps4");
    if (chlccPs3Widget) {
        chlccPs3Widget.setValue("Dependencies", platformComponentName);
    }
    if (cclccPs4Widget) {
        cclccPs4Widget.setValue("Dependencies", platformComponentName);
    }

    const pageTargetDesktop = gui.pageWidgetByObjectName("DynamicTargetWidget");
    const pageTargetMobile = gui.pageWidgetByObjectName("DynamicTargetWidgetMobile");
    installer.setDefaultPageVisible(QInstaller.StartMenuSelection, platformComponentName === "com.committeeofzero.impacto.windows");

    if (platform !== "desktop" && pageTargetDesktop) {
        installer.removeWizardPage(component, "TargetWidget");
    } else if (platform === "desktop" && pageTargetMobile) {
        installer.removeWizardPage(component, "TargetWidgetMobile");
    }

    if (platform === "desktop" && !pageTargetDesktop) {
        installer.addWizardPage(component, "TargetWidget", QInstaller.StartMenuSelection);
    } else if (platform !== "desktop" && !pageTargetMobile) {
        installer.addWizardPage(component, "TargetWidgetMobile", QInstaller.StartMenuSelection);
    }
    installer.recalculateAllComponents();
}

function LeftPlatformSelection() {
    const platform = installer.value("Platform");
    // give the illusion of an updater if an existing install is detected, a la controller.qs
    const existingInstall = getExistingInstall();
    if (platform === "desktop" && existingInstall) {
        installer.setValue("ExistingMaintenanceTool", existingInstall);
        installer.setValue("TargetDir", "");

        installer.setDefaultPageVisible(QInstaller.TargetDirectory, false);
        installer.setDefaultPageVisible(QInstaller.ReadyForInstallation, false);
        installer.setDefaultPageVisible(QInstaller.ComponentSelection, false);
        installer.setDefaultPageVisible(QInstaller.StartMenuSelection, false);
        installer.setDefaultPageVisible(QInstaller.PerformInstallation, false);
        installer.setDefaultPageVisible(QInstaller.LicenseCheck, false);

        installer.addWizardPage(component, "UpdateWaitingRoom", QInstaller.LicenseCheck)
        installer.removeWizardPage(component, "TargetWidget");
        gui.setVisible(false);
        gui.clickButton(buttons.NextButton);
        return;
    }
    UpdatePlatformSelection(platform);
}

function GetTargetPlatformComponent() {
    const platform = installer.value("Platform");
    if (platform === "android" || platform === "switch") {
        return platform;
    }

    // Otherwise it's desktop, so detect which OS
    switch (systemInfo.productType) {
        case "windows":
            return "windows";
        case "macos":
            return systemInfo.currentCpuArchitecture === "arm64"
                ? "macos_arm64"
                : "macos_x64";
        default:
            // TempleOS users get fucked lmao
            return "linux";
    }
}

Component.prototype.isDefault = function () {
    return true;
}

function GetAppDataDir() {
    const productName = installer.value("Name");
    const publisher = installer.value("Publisher");
    const appDataDir = `${QDesktopServices.storageLocation(QDesktopServices.GenericDataLocation)}/${publisher}/${productName}`;
    return appDataDir;
}

function IsMacApplicationsTargetDir(targetDir) {
    const systemApps = installer.value("ApplicationsDir");
    const userApps = QDesktopServices.storageLocation(QDesktopServices.ApplicationsLocation);
    return targetDir === systemApps || targetDir.startsWith(`${systemApps}/`)
        || targetDir === userApps || targetDir.startsWith(`${userApps}/`);
}

function TargetDirDefault() {
    const productName = installer.value("Name");
    const publisher = installer.value("Publisher");

    let localApplicationInstall = ""
    if (systemInfo.productType === "windows" || systemInfo.kernelType === "linux") {
        localApplicationInstall = GetAppDataDir();
    } else if (systemInfo.productType === "macos") {
        const userApps = QDesktopServices.storageLocation(QDesktopServices.ApplicationsLocation);
        localApplicationInstall = `${userApps}/${publisher}`;
    } else {
        localApplicationInstall = `${installer.value("HomeDir")}/${publisher}/${productName}`;
    }

    return localApplicationInstall;
}
function TargetDirSubdirParentDefault() {
    if (systemInfo.productType === "macos" && IsMacApplicationsTargetDir(installer.value("TargetDir"))) {
        return GetAppDataDir();
    }
    return installer.value("TargetDir");
}

function TargetDirectoriesDesktopPageInserted(widget, page) {
    console.log("Setting up Target Directories Page for Desktop Install");
    installer.setValidatorForCustomPage(component, "TargetWidget", "validatePage");

    gui.findChild(widget, "labelImpactoError").setVisible(false);
    gui.findChild(widget, "labelGamedataError").setVisible(false);
    gui.findChild(widget, "labelPatchesError").setVisible(false);
    gui.findChild(widget, "labelProfilesError").setVisible(false);

    gui.findChild(widget, "targetChooserImpacto").clicked.connect(this, targetChooserImpactoCallback);
    gui.findChild(widget, "targetChooserGamedata").clicked.connect(this, targetChooserGamedataCallback);
    gui.findChild(widget, "targetChooserPatches").clicked.connect(this, targetChooserPatchesCallback);
    gui.findChild(widget, "targetChooserProfiles").clicked.connect(this, targetChooserProfilesCallback);

    const targetDirectoryGamedata = gui.findChild(widget, "targetDirectoryGamedata");
    const targetDirectoryPatches = gui.findChild(widget, "targetDirectoryPatches");
    const targetDirectoryProfiles = gui.findChild(widget, "targetDirectoryProfiles");

    widget.targetDirectoryImpacto.textChanged.connect(this, Component.prototype.targetChangedImpacto);
    targetDirectoryGamedata.textChanged.connect(this, Component.prototype.targetChangedGamedata);
    targetDirectoryPatches.textChanged.connect(this, Component.prototype.targetChangedPatches);
    targetDirectoryProfiles.textChanged.connect(this, Component.prototype.targetChangedProfiles);

    widget.targetDirectoryImpacto.text = installer.toNativeSeparators(TargetDirDefault());
    const defaultSubdirParent = installer.toNativeSeparators(TargetDirSubdirParentDefault());
    targetDirectoryGamedata.text = defaultSubdirParent;
    targetDirectoryPatches.text = defaultSubdirParent;
    targetDirectoryProfiles.text = defaultSubdirParent;

    gui.findChild(widget, "advancedConfig").setVisible(widget.checkBoxAdvanced.checked);
    widget.checkBoxAdvanced.stateChanged.connect(this, CheckboxAdvancedChanged);
    installer.setValue("CreateStartMenuShortcut", widget.checkBoxStartMenu.checked ? "1" : "0");
    widget.checkBoxStartMenu.stateChanged.connect(this, CheckboxStartMenuChanged);
    installer.setValue("CreateDesktopShortcut", widget.checkBoxDesktop.checked ? "1" : "0");
    widget.checkBoxDesktop.stateChanged.connect(this, CheckboxDesktopChanged);
}

function CheckboxAdvancedChanged(newState) {
    const widget = gui.pageWidgetByObjectName("DynamicTargetWidget");
    gui.findChild(widget, "advancedConfig").setVisible(newState == Qt.Checked);
    if (installer.value("TargetDir") === TargetDirDefault()
        || (systemInfo.productType === "macos" && IsMacApplicationsTargetDir(installer.value("TargetDir")))) {
        const defaultSubdirParent = installer.toNativeSeparators(TargetDirSubdirParentDefault());
        gui.findChild(widget, "targetDirectoryGamedata").text = defaultSubdirParent;
        gui.findChild(widget, "targetDirectoryPatches").text = defaultSubdirParent;
        gui.findChild(widget, "targetDirectoryProfiles").text = defaultSubdirParent;
    }
}

function CheckboxStartMenuChanged(newState) {
    const isChecked = newState == Qt.Checked;
    installer.setValue("CreateStartMenuShortcut", isChecked ? "1" : "0");
    installer.setDefaultPageVisible(QInstaller.StartMenuSelection, isChecked);
}

function CheckboxDesktopChanged(newState) {
    installer.setValue("CreateDesktopShortcut", newState == Qt.Checked ? "1" : "0");
}

function TargetDirectoriesMobilePageInserted(widget) {
    console.log("Setting up Target Directories Page for Mobile Install");
    installer.setValidatorForCustomPage(component, "TargetWidgetMobile", "validatePageMobile");

    gui.findChild(widget, "labelImpactoError").setVisible(false);
    widget.targetChooserImpacto.clicked.connect(this, targetChooserImpactoMobileCallback);

    widget.targetDirectoryImpacto.textChanged.connect(this, Component.prototype.targetChangedImpactoMobile);
    widget.targetDirectoryImpacto.text = installer.toNativeSeparators("");
}

Component.prototype.onWizardPageInsertionRequested = (widget, page) => {
    if (widget.objectName == "TargetWidget") {
        TargetDirectoriesDesktopPageInserted(widget, page);
    } else if (widget.objectName == "TargetWidgetMobile") {
        TargetDirectoriesMobilePageInserted(widget, page);
    }
}


Component.prototype.onWizardPageRemovalRequested = (widget) => {
    if (widget.objectName == "TargetWidget") {
        console.log("Removing Target Directories Page");
        gui.findChild(widget, "targetChooserImpacto").clicked.disconnect(this, targetChooserImpactoCallback);
        gui.findChild(widget, "targetChooserGamedata").clicked.disconnect(this, targetChooserGamedataCallback);
        gui.findChild(widget, "targetChooserPatches").clicked.disconnect(this, targetChooserPatchesCallback);
        gui.findChild(widget, "targetChooserProfiles").clicked.disconnect(this, targetChooserProfilesCallback);

        widget.targetDirectoryImpacto.textChanged.disconnect(this, Component.prototype.targetChangedImpacto);
        gui.findChild(widget, "targetDirectoryGamedata").textChanged.disconnect(this, Component.prototype.targetChangedGamedata);
        gui.findChild(widget, "targetDirectoryPatches").textChanged.disconnect(this, Component.prototype.targetChangedPatches);
        gui.findChild(widget, "targetDirectoryProfiles").textChanged.disconnect(this, Component.prototype.targetChangedProfiles);
        widget.checkBoxAdvanced.stateChanged.disconnect(this, CheckboxAdvancedChanged);
        widget.checkBoxStartMenu.stateChanged.disconnect(this, CheckboxStartMenuChanged);
        widget.checkBoxDesktop.stateChanged.disconnect(this, CheckboxDesktopChanged);
    } else if (widget.objectName == "TargetWidgetMobile") {
        console.log("Removing Target Directories Page for Mobile Install");
        widget.targetChooserImpacto.clicked.disconnect(this, targetChooserImpactoMobileCallback);
        widget.targetDirectoryImpacto.textChanged.disconnect(this, Component.prototype.targetChangedImpactoMobile);
    }
}


Component.prototype.chooseTarget = function (widgetName, installerKey, pageName) {
    const widget = gui.pageWidgetByObjectName(pageName);
    if (widget != null) {
        const targetDirectory = gui.findChild(widget, widgetName);
        const hintDirectory = installer.toNativeSeparators(targetDirectory.text || installer.value(installerKey));
        const newTarget = QFileDialog.getExistingDirectory("Choose your target directory.", hintDirectory);
        if (newTarget != "")
            targetDirectory.text = installer.toNativeSeparators(newTarget);
    }
}

Component.prototype.targetChanged = function (text, storedKey, validationKey, pageName = "DynamicTargetWidget", subdir = "") {
    const widget = gui.pageWidgetByObjectName(pageName);
    if (widget == null) return;

    const errorLabel = gui.findChild(widget, `label${validationKey}Error`);
    if (text != "") {
        let trimmedText = text;
        if (text.endsWith("/") || (systemInfo.productType === "windows" && text.endsWith("\\"))) {
            trimmedText = text.slice(0, -1);
        }
        const fullPath = subdir !== ""
            ? installer.toNativeSeparators(`${trimmedText}/${subdir}`)
            : trimmedText;
        installer.setValue(storedKey, fullPath);
        if (!validateTargetDirectories(fullPath, storedKey)) {
            errorLabel.setVisible(true);
            errorLabel.styleSheet = "color: red;"
            errorLabel.text = `Directory is not empty.`;
            targetDirectoriesValidationState[validationKey] = false;
        } else {
            errorLabel.setVisible(false);
            targetDirectoriesValidationState[validationKey] = true;
        }
    } else {
        targetDirectoriesValidationState[validationKey] = false;
        errorLabel.setVisible(true);
        errorLabel.styleSheet = "color: red;"
        errorLabel.text = `Please select a valid directory.`;
    }
    widget.complete = Object.values(targetDirectoriesValidationState).every((value) => value === true);
}

Component.prototype.validatePage = function () {
    const widget = gui.pageWidgetByObjectName("DynamicTargetWidget");

    if (!widget.complete)
        return false;

    if (!widget.visible)
        return true;

    const directoryKeys = [
        "TargetDir",
        "TargetDirGamedata",
        "TargetDirPatches",
        "TargetDirProfiles",
    ];

    let hasExistingFiles = false;

    for (let i = 0; i < directoryKeys.length; ++i) {
        const key = directoryKeys[i];
        if (!validateTargetDirectories(installer.value(key), key)) {
            hasExistingFiles = true;
            break;
        }
    }

    if (hasExistingFiles) {
        const result = QMessageBox.warning(
            "installerPage.targetDirectoryValidation",
            "Existing files",
            "One or more installation directories are not empty. Continue?",
            QMessageBox.Yes | QMessageBox.No
        );

        if (result !== QMessageBox.Yes)
            return false;
    }

    return true;
};

function validateTargetDirectories(path, key) {
    const fileCount = installer.folderFileCount(path);
    if (key === "TargetDir" && fileCount === 1 && installer.fileExists(`${path}/saves`)) {
        return true;
    }
    return fileCount <= 0;
}

Component.prototype.validatePageMobile = function () {
    const widget = gui.pageWidgetByObjectName("DynamicTargetWidgetMobile");

    if (!widget.complete)
        return false;

    if (!widget.visible)
        return true;

    const hasExistingFiles = !validateTargetDirectories(installer.value("TargetDir"));
    if (hasExistingFiles) {
        const result = QMessageBox.warning(
            "installerPage.targetDirectoryValidation",
            "Existing files",
            "One or more installation directories are not empty. Continue?",
            QMessageBox.Yes | QMessageBox.No
        );

        if (result !== QMessageBox.Yes)
            return false;
    }

    return true;
};


Component.prototype.targetChangedImpacto = function (text) {
    Component.prototype.targetChanged(text, "TargetDir", "Impacto");
    const widget = gui.pageWidgetByObjectName("DynamicTargetWidget");
    if (targetDirectoriesValidationState.Impacto && !widget.checkBoxAdvanced.checked) {
        const targetDirectoryGamedata = gui.findChild(widget, "targetDirectoryGamedata");
        const targetDirectoryPatches = gui.findChild(widget, "targetDirectoryPatches");
        const targetDirectoryProfiles = gui.findChild(widget, "targetDirectoryProfiles");
        const defaultSubdirParent = installer.toNativeSeparators(TargetDirSubdirParentDefault());
        targetDirectoryGamedata.text = defaultSubdirParent;
        targetDirectoryPatches.text = defaultSubdirParent;
        targetDirectoryProfiles.text = defaultSubdirParent;
    }
}
Component.prototype.targetChangedGamedata = function (text) {
    Component.prototype.targetChanged(text, "TargetDirGamedata", "Gamedata", "DynamicTargetWidget", "gamedata")
}
Component.prototype.targetChangedPatches = function (text) {
    Component.prototype.targetChanged(text, "TargetDirPatches", "Patches", "DynamicTargetWidget", "patches")
}

Component.prototype.targetChangedProfiles = function (text) {
    Component.prototype.targetChanged(text, "TargetDirProfiles", "Profiles", "DynamicTargetWidget", "profiles")
}
Component.prototype.targetChangedImpactoMobile = function (text) {
    targetDirectoriesValidationState.Gamedata = true;
    targetDirectoriesValidationState.Patches = true;
    targetDirectoriesValidationState.Profiles = true;
    Component.prototype.targetChanged(text, "TargetDir", "Impacto", "DynamicTargetWidgetMobile");
    if (!targetDirectoriesValidationState.Impacto) return;

    installer.setValue("TargetDirGamedata", installer.toNativeSeparators(text + "/impacto/gamedata"));
    installer.setValue("TargetDirPatches", installer.toNativeSeparators(text + "/impacto/patches"));
    installer.setValue("TargetDirProfiles", installer.toNativeSeparators(text + "/impacto/profiles"));
}

function getExistingInstall() {
    const organization = installer.value("Publisher");
    const application = installer.value("Name");
    const maintenanceToolPath = installer.readGlobalConfig(
        organization, application, "MaintenanceToolPath", "");

    if (maintenanceToolPath === "") return null;

    // Fix the incorrect name and missed signature on previous updater
    if (systemInfo.productType === "macos") {
        const legacyPath = `${maintenanceToolPath.slice(0, -4)}-${systemInfo.currentCpuArchitecture}.app`;
        if (!installer.fileExists(maintenanceToolPath) && installer.fileExists(legacyPath)) {
            if (installer.execute("mv", [legacyPath, maintenanceToolPath])[1] !== 0)
                return null;
            if (installer.execute("codesign", ["--force", "--sign", "-", maintenanceToolPath])[1] !== 0)
                return null;
        }
    }

    return installer.fileExists(maintenanceToolPath)
        ? maintenanceToolPath
        : null;
}
