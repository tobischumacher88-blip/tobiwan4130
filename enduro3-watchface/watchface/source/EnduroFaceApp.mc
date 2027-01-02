import Toybox.Application;
import Toybox.WatchUi;

class EnduroFaceApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [new EnduroFaceView()];
    }
}
