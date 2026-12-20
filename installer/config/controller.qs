let welcomeMarkdown;

function Controller() {
    installer.setDefaultPageVisible(QInstaller.TargetDirectory, false);

    if (installer.isInstaller()) {
        const music = gui.musicPlayer();
        if (music) {
            music.setSource("qrc:/resources/bgm.m4a");
            music.play();
            music.setVolume(0.25);
            gui.showMuteButton(true);
        }
    }
}

Controller.prototype.IntroductionPageCallback = function () {
    const widget = gui.currentPageWidget();
    if (widget == null) {
        return;
    }
    if (welcomeMarkdown || !installer.isInstaller()) return;

    welcomeMarkdown = installer.readFile(":/resources/welcome.md", "UTF-8");

    if (widget.MessageLabel.text !== welcomeMarkdown) {
        widget.MessageLabel.textFormat = 3;
        widget.MessageLabel.openExternalLinks = true;
        widget.MessageLabel.setText(welcomeMarkdown);
    }
}

Controller.prototype.FinishedPageCallback = function () {
    const wasUpdated = installer.containsValue("ExistingMaintenanceTool");
    if (wasUpdated) {
        const finishedPage = gui.currentPageWidget();
        const maintenanceToolStatus = Number(installer.value("MaintenanceToolStatus"));
        if (maintenanceToolStatus == 0) finishedPage.MessageLabel.text = `Operation completed.`;
        if (maintenanceToolStatus == 1) finishedPage.MessageLabel.text = `Operation failed.`;
        if (maintenanceToolStatus == 3) finishedPage.MessageLabel.text = `Operation canceled.`;
    }
}


function componentIsSelected(widget) {
    if (!widget) return false;
    return (widget.isInstalled() || widget.installationRequested()) &&
        !widget.uninstallationRequested();
}


Controller.prototype.onSelectionChange = function () {
    const page = gui.currentPageWidget();
    page.completeChanged.disconnect(this, Controller.prototype.onSelectionChange); // Prevent recursive calls

    // If either CCLCC PS4 patches are selected, automatically select the CCLCC PS4 assets component and don't allow unchecking.
    const cclccPs4Eng = installer.componentByName("com.committeeofzero.cclcc.ps4.patch.eng");
    const cclccPs4Jpn = installer.componentByName("com.committeeofzero.cclcc.ps4.patch.jpn");
    const cclccPs4Assets = installer.componentByName("com.committeeofzero.cclcc.ps4.assets");
    if (cclccPs4Assets) {
        const cclccPs4Selected = componentIsSelected(cclccPs4Eng) || componentIsSelected(cclccPs4Jpn);
        if (cclccPs4Selected) {
            page.selectComponent("com.committeeofzero.cclcc.ps4.assets");
            cclccPs4Assets.enabled = false;
        } else {
            cclccPs4Assets.enabled = true;
        }
    }

    // If either CHLCC PS3 patches are selected, automatically select the CHLCC PS3 assets component and don't allow unchecking.

    const chlccPs3Eng = installer.componentByName("com.committeeofzero.chlcc.ps3.patch.eng");
    const chlccPs3Jpn = installer.componentByName("com.committeeofzero.chlcc.ps3.patch.jpn");
    const chlccPs3Assets = installer.componentByName("com.committeeofzero.chlcc.ps3.assets");
    if (chlccPs3Assets) {
        const chlccPs3Selected = componentIsSelected(chlccPs3Eng) || componentIsSelected(chlccPs3Jpn);
        if (chlccPs3Selected) {
            page.selectComponent("com.committeeofzero.chlcc.ps3.assets");
            chlccPs3Assets.enabled = false;
        } else {
            chlccPs3Assets.enabled = true;
        }
    }

    validateSelection();

    page.completeChanged.connect(this, Controller.prototype.onSelectionChange);
};

Controller.prototype.ComponentSelectionPageCallback = function () {
    const page = gui.pageByObjectName("ComponentSelectionPage");
    if (!page || !page.visible) return;
    if (!installer.isInstaller()) {
        const componentImpactoAndroid = installer.componentByName("com.committeeofzero.impacto.android");
        if (componentImpactoAndroid) {
            componentImpactoAndroid.enabled = false;
            componentImpactoAndroid.setValue("Virtual", "true");
        }
        const componentImpactoSwitch = installer.componentByName("com.committeeofzero.impacto.switch");
        if (componentImpactoSwitch) {
            componentImpactoSwitch.enabled = false;
            componentImpactoSwitch.setValue("Virtual", "true");
        }
    }

    // Prevents removing impacto desktop components in add/remove page
    const desktopComponentNames = [
        "com.committeeofzero.impacto.windows",
        "com.committeeofzero.impacto.macos_x64",
        "com.committeeofzero.impacto.macos_arm64",
        "com.committeeofzero.impacto.linux",
    ];

    for (const name of desktopComponentNames) {
        const desktopComponent = installer.componentByName(name);
        if (desktopComponent) {
            desktopComponent.enabled = false;
        }
    }
    // Validate selections and hook up signal
    Controller.prototype.onSelectionChange();
};

function addCclccPs4AssetsInstallPage() {
    const componentCclccPs4Assets = installer.componentByName("com.committeeofzero.cclcc.ps4.assets");
    if (componentCclccPs4Assets) {
        const pageCclccPs4Assets = gui.pageWidgetByObjectName("DynamicPathPage_CCLCC_PS4");
        if (componentCclccPs4Assets.installationRequested()) {
            if (!pageCclccPs4Assets) {
                installer.addWizardPage(componentCclccPs4Assets, "PathPage_CCLCC_PS4", QInstaller.ReadyForInstallation);
            }
        } else if (pageCclccPs4Assets) {
            installer.removeWizardPage(componentCclccPs4Assets, "PathPage_CCLCC_PS4");
        }
    }
}

function addChlccPs3AssetsInstallPage() {
    const componentChlccPs3Assets = installer.componentByName("com.committeeofzero.chlcc.ps3.assets");
    if (componentChlccPs3Assets) {
        const pageChlccPs3Assets = gui.pageWidgetByObjectName("DynamicPathPage_CHLCC_PS3");
        if (componentChlccPs3Assets.installationRequested()) {
            if (!pageChlccPs3Assets) {
                installer.addWizardPage(componentChlccPs3Assets, "PathPage_CHLCC_PS3", QInstaller.ReadyForInstallation);
            }
        } else if (pageChlccPs3Assets) {
            installer.removeWizardPage(componentChlccPs3Assets, "PathPage_CHLCC_PS3");
        }
    }
}

function validateSelection() {
    addCclccPs4AssetsInstallPage();
    addChlccPs3AssetsInstallPage();
}

Controller.prototype.DynamicTargetWidgetMobileCallback = function () {
    console.log("Setting to portable install");
    installer.setPortableInstaller();
}

Controller.prototype.DynamicUpdateWaitingRoomCallback = function () {
    const waitingPage = gui.pageByObjectName("DynamicUpdateWaitingRoom");
    waitingPage.setComplete(false);
    const tempDir = QDesktopServices.storageLocation(QDesktopServices.TempLocation);
    const tempRepo = `${tempDir}/tmpImpactoInstallRepository`;
    const tempCache = `${tempDir}/tmpImpactoInstallCache`;
    console.log(`Temp Repo Location: ${tempRepo}`);
    let bin = installer.value("InstallerFilePath");
    if (systemInfo.kernelType === "darwin") {
        // ImpactoInstaller.app/Contents/MacOS/ImpactoInstaller -> 
        // ImpactoInstaller.app/Contents/Resources/installer.dat
        bin = installer.value("InstallerDirPath") + "/../Resources/installer.dat";
    }
    installer.performOperation("CreateLocalRepository", [bin, tempRepo, "UNDOOPERATION", ""]);
    const existingInstall = installer.value("ExistingMaintenanceTool");
    const output =
        (() => {
            if (systemInfo.productType === "windows") {
                return installer.execute(
                    "cmd", ["/c", "start", "", "/wait", existingInstall, "--add-temp-repository", tempRepo, "--cache-path", tempCache]
                );
            } else if (systemInfo.productType === "macos") {
                return installer.execute(
                    "open",
                    ["-W", existingInstall, "--args",
                        "--add-temp-repository", tempRepo,
                        "--cache-path", tempCache]
                );
            } else {
                return installer.execute(
                    existingInstall,
                    ["--add-temp-repository", tempRepo, "--cache-path", tempCache]
                );
            }
        })();

    // Wait for the maintenance tool to finish running.
    // Required since the maintenance tool self restart as a detached process and exit before the operation is complete.
    let misses = 0;
    while (misses < 3) {
        misses = installer.isProcessRunning(installer.value("MaintenanceToolName")) ? 0 : misses + 1;
        installer.sleep(250);
    }

    installer.performOperation("Rmdir", [tempRepo, "FORCE"]);
    installer.performOperation("Rmdir", [tempCache, "FORCE"]);
    waitingPage.setComplete(true);
    gui.clickButton(buttons.NextButton);
    gui.setVisible(true);
}

Controller.prototype.LicenseAgreementPageCallback = function () {
    const page = gui.currentPageWidget();

    // Hide and accept license
    if (page != null) {
        page.AcceptLicenseCheckBox.checked = true;

        page.AcceptLicenseCheckBox.visible = false;
        if (page.AcceptLicenseLabel) {
            page.AcceptLicenseLabel.visible = false;
        }
    }
};