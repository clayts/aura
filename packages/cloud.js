// cloud's GNOME Shell extension (see cloud.sh): a Cloud toggle in Quick
// Settings, which runs cloud mount or cloud unmount. It's on while Cloud is
// mounted, however that happened, such as by the cloud command or ejecting it
// in Nautilus, and a cloud then shows in the top bar. If mounting or
// unmounting fails, a notification says why.

import Gio from "gi://Gio";
import GLib from "gi://GLib";
import GObject from "gi://GObject";
import * as Main from "resource:///org/gnome/shell/ui/main.js";
import { Extension } from "resource:///org/gnome/shell/extensions/extension.js";
import {
  QuickToggle,
  SystemIndicator,
} from "resource:///org/gnome/shell/ui/quickSettings.js";

Gio._promisify(Gio.Subprocess.prototype, "communicate_utf8_async");

// The cloud command, filled in by packages/default.nix
const CLOUD = "@cloud@";
// Where cloud.sh mounts Cloud
const MOUNT = `/run/media/${GLib.get_user_name()}/user/cloud/Cloud`;
const ICON = "weather-overcast-symbolic";

const CloudIndicator = GObject.registerClass(
  class CloudIndicator extends SystemIndicator {
    constructor() {
      super();
      this._icon = this._addIndicator();
      this._icon.iconName = ICON;

      // Clicking flips it before clicked, so it's then what was asked for
      this._toggle = new QuickToggle({
        title: "Cloud",
        iconName: ICON,
        toggleMode: true,
      });
      this._toggle.connect("clicked", () =>
        this._run(this._toggle.checked ? "mount" : "unmount")
      );
      this.quickSettingsItems.push(this._toggle);

      // The mounts Nautilus lists, Cloud among them while it's mounted
      this._volumes = Gio.VolumeMonitor.get();
      this._volumes.connectObject(
        "mount-added",
        () => this._sync(),
        "mount-removed",
        () => this._sync(),
        this
      );
      this._sync();
    }

    _sync() {
      const mounted = this._volumes
        .get_mounts()
        .some((mount) => mount.get_root().get_path() === MOUNT);
      this._toggle.checked = mounted;
      this._icon.visible = mounted;
    }

    // Runs cloud mount or cloud unmount, with the toggle greyed out meanwhile
    async _run(command) {
      this._toggle.reactive = false;
      let error;
      try {
        const proc = Gio.Subprocess.new(
          [CLOUD, command],
          Gio.SubprocessFlags.STDOUT_SILENCE | Gio.SubprocessFlags.STDERR_PIPE
        );
        const [, stderr] = await proc.communicate_utf8_async(null, null);
        if (!proc.get_successful())
          error = stderr.trim().replace(/^cloud: /, "");
      } catch (e) {
        error = e.message;
      }
      if (this._destroyed) return;
      if (error !== undefined)
        Main.notifyError(`Couldn't ${command} Cloud`, error);
      this._toggle.reactive = true;
      this._sync();
    }

    destroy() {
      this._destroyed = true;
      this._volumes.disconnectObject(this);
      this._toggle.destroy();
      super.destroy();
    }
  }
);

export default class CloudExtension extends Extension {
  enable() {
    this._indicator = new CloudIndicator();
    Main.panel.statusArea.quickSettings.addExternalIndicator(this._indicator);
  }

  disable() {
    this._indicator.destroy();
    this._indicator = null;
  }
}
