/// Mobile and test builds. The browser fullscreen calls live in the web file,
/// which is not compiled into the mobile app.
void setProjectionFullscreenExitHandler(void Function()? onExit) {}

void enterProjectionDisplay() {}

void leaveProjectionDisplay() {}

void toggleProjectionFullscreen() {}
