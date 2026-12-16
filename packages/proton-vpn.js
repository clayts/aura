// A Proton VPN toggle in Quick Settings. It's on while the app's VPN
// connection is up, showing the server, and a VPN icon then shows in the top
// bar. Turning it on starts the app, which connects on startup; turning it
// off disconnects the app and quits it. If that fails, a notification says
// why.
//
// NetworkManager can't connect by itself: the app makes a new connection
// for each connect and deletes it on disconnect. So the toggle drives the
// app, by clicking items in its tray menu over D-Bus, and the app keeps its
// kill switch and status in step.
//
// GNOME's own VPN toggle and icon would show Proton's connection too, so
// they're hidden while there's no other VPN to show.

import Gio from "gi://Gio";
import GLib from "gi://GLib";
import GObject from "gi://GObject";
import NM from "gi://NM";
import Shell from "gi://Shell";
import * as Main from "resource:///org/gnome/shell/ui/main.js";
import { Extension } from "resource:///org/gnome/shell/extensions/extension.js";
import {
  QuickToggle,
  SystemIndicator,
} from "resource:///org/gnome/shell/ui/quickSettings.js";

const APP = "proton.vpn.app.gtk.desktop";
const ICON = "network-vpn-symbolic";
// The app names its connection "ProtonVPN <server>", such as ProtonVPN CH#1119
const CONNECTION_PREFIX = "ProtonVPN ";
// The app's tray icon, a StatusNotifierItem whose menu (com.canonical.dbusmenu
// at /MenuBar) holds "Connect" or "Disconnect", and "Quit"
const TRAY_PREFIX = "org.kde.StatusNotifierItem-proton.vpn.app.gtk-";
// The app numbers its menu items from 1; a handful of entries plus any
// pinned servers stays well under this
const TRAY_MAX_ID = 40;

// GNOME's own VPN toggle and top bar icon list every VPN connection, Proton's
// among them, so they'd show beside ours while it's connected. Hide them while
// all the VPN connections NetworkManager has are Proton's
class BuiltinVPNHider {
  constructor() {
    // GNOME's network indicator is set up asynchronously
    this._idle = GLib.idle_add(GLib.PRIORITY_DEFAULT_IDLE, () => {
      this._idle = null;
      this._network = Main.panel.statusArea.quickSettings._network;
      const toggle = this._network?._vpnToggle;
      const icon = this._network?._vpnIndicator;
      // If GNOME has changed, show both rather than fail
      if (!toggle || !icon) return GLib.SOURCE_REMOVE;
      this._toggle = toggle;
      this._icon = icon;
      for (const actor of [toggle, icon])
        actor.connectObject("notify::visible", () => this._sync(), this);
      // Removing another VPN leaves the toggle showing, unnotified
      this._network._client?.connectObject(
        "connection-removed",
        () => this._sync(),
        this
      );
      this._sync();
      return GLib.SOURCE_REMOVE;
    });
  }

  _sync() {
    const onlyProton = (this._network._client?.get_connections() ?? [])
      .filter((c) => ["vpn", "wireguard"].includes(c.get_connection_type()))
      .every((c) => c.get_id().startsWith(CONNECTION_PREFIX));
    if (!onlyProton) return;
    // Hiding notifies visible again, but then there's nothing to do
    for (const actor of [this._toggle, this._icon])
      if (actor.visible) actor.visible = false;
  }

  destroy() {
    if (this._idle) GLib.Source.remove(this._idle);
    if (!this._toggle) return;
    this._toggle.disconnectObject(this);
    this._icon.disconnectObject(this);
    this._network._client?.disconnectObject(this);
    // Have GNOME show them again as it would have
    this._toggle._sync?.();
    this._icon.visible = this._toggle.checked;
  }
}

const ProtonVPNIndicator = GObject.registerClass(
  class ProtonVPNIndicator extends SystemIndicator {
    constructor() {
      super();
      this._icon = this._addIndicator();
      this._icon.iconName = ICON;
      this._icon.visible = false;

      this._toggle = new QuickToggle({ title: "Proton VPN", iconName: ICON });
      this._toggle.connect("clicked", () => this._run());
      this.quickSettingsItems.push(this._toggle);

      this._sync();
      NM.Client.new_async(null, (_, result) => {
        if (this._destroyed) return;
        this._client = NM.Client.new_finish(result);
        this._client.connectObject(
          "notify::active-connections",
          () => this._sync(),
          this
        );
        this._sync();
      });
    }

    // The app's active VPN connection's name, if it has one
    _connection() {
      return this._client
        ?.get_active_connections()
        .map((connection) => connection.get_id())
        .find((id) => id?.startsWith(CONNECTION_PREFIX));
    }

    _sync() {
      const connection = this._connection();
      this._toggle.checked = connection !== undefined;
      this._toggle.subtitle =
        connection?.slice(CONNECTION_PREFIX.length) ?? null;
      this._icon.visible = connection !== undefined;
    }

    // Starts or stops the app, with the toggle greyed out meanwhile
    async _run() {
      const connect = !this._toggle.checked;
      this._toggle.reactive = false;
      try {
        await (connect ? this._connect() : this._disconnect());
      } catch (e) {
        if (!this._destroyed)
          Main.notifyError(
            `Couldn't ${connect ? "connect" : "disconnect"} Proton VPN`,
            e.message
          );
      }
      if (this._destroyed) return;
      this._toggle.reactive = true;
      this._sync();
    }

    // The app connects when it starts, so start it, first quitting it if it's
    // running disconnected
    async _connect() {
      const tray = await this._trayName();
      if (tray) {
        await this._clickTray(tray, "Quit");
        await this._waitFor(
          async () => !(await this._trayName()),
          "the app to quit"
        );
      }
      const app = Shell.AppSystem.get_default().lookup_app(APP);
      if (!app) throw new Error(`${APP} isn't installed`);
      app.activate();
      await this._waitFor(
        () => this._connection() !== undefined,
        "the app to connect",
        60
      );
    }

    // Quitting while connected would ask first, so disconnect, then quit
    async _disconnect() {
      const tray = await this._trayName();
      if (!tray) throw new Error("The app isn't running");
      await this._clickTray(tray, "Disconnect");
      await this._waitFor(
        async () => (await this._trayItems(tray)).has("Connect"),
        "the app to disconnect"
      );
      await this._clickTray(tray, "Quit");
    }

    _call(name, path, iface, method, params, replyType) {
      return Gio.DBus.session.call(
        name,
        path,
        iface,
        method,
        params,
        replyType ? new GLib.VariantType(replyType) : null,
        Gio.DBusCallFlags.NONE,
        -1,
        null
      );
    }

    // The tray icon's bus name, or undefined when the app isn't running
    async _trayName() {
      const [names] = (
        await this._call(
          "org.freedesktop.DBus",
          "/org/freedesktop/DBus",
          "org.freedesktop.DBus",
          "ListNames",
          null,
          "(as)"
        )
      ).deepUnpack();
      return names.find((name) => name.startsWith(TRAY_PREFIX));
    }

    // The tray menu's items, as a map from label to id
    async _trayItems(tray) {
      const ids = Array.from({ length: TRAY_MAX_ID }, (_, i) => i + 1);
      const [items] = (
        await this._call(
          tray,
          "/MenuBar",
          "com.canonical.dbusmenu",
          "GetGroupProperties",
          new GLib.Variant("(aias)", [ids, ["label"]]),
          "(a(ia{sv}))"
        )
      ).deepUnpack();
      return new Map(
        items
          .filter(([, props]) => props.label)
          .map(([id, props]) => [props.label.unpack(), id])
      );
    }

    async _clickTray(tray, label) {
      const id = (await this._trayItems(tray)).get(label);
      if (id === undefined)
        throw new Error(`The app's tray menu has no ${label}`);
      await this._call(
        tray,
        "/MenuBar",
        "com.canonical.dbusmenu",
        "Event",
        new GLib.Variant("(isvu)", [
          id,
          "clicked",
          GLib.Variant.new_string(""),
          0,
        ])
      );
    }

    // Checks every quarter second, for up to this many seconds
    async _waitFor(check, what, seconds = 15) {
      for (let i = 0; i < seconds * 4; i++) {
        if (await check()) return;
        await new Promise((resolve) => {
          this._timeout = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 250, () => {
            this._timeout = null;
            resolve();
            return GLib.SOURCE_REMOVE;
          });
        });
        if (this._destroyed) throw new Error("Proton VPN toggle was disabled");
      }
      throw new Error(`Gave up waiting for ${what}`);
    }

    destroy() {
      this._destroyed = true;
      if (this._timeout) GLib.Source.remove(this._timeout);
      this._client?.disconnectObject(this);
      this._toggle.destroy();
      super.destroy();
    }
  }
);

export default class ProtonVPNExtension extends Extension {
  enable() {
    this._indicator = new ProtonVPNIndicator();
    Main.panel.statusArea.quickSettings.addExternalIndicator(this._indicator);
    this._hider = new BuiltinVPNHider();
  }

  disable() {
    this._hider.destroy();
    this._hider = null;
    this._indicator.destroy();
    this._indicator = null;
  }
}
