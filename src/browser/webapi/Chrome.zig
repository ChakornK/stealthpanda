// Copyright (C) 2023-2026  Lightpanda (Selecy SAS)
//
// Francis Bouvier <francis@lightpanda.io>
// Pierre Tachoire <pierre@lightpanda.io>
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as
// published by the Free Software Foundation, either version 3 of the
// License, or (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

const lp = @import("lightpanda");
const js = @import("../js/js.zig");
const Execution = js.Execution;
const testing = @import("../../testing.zig");

pub fn registerTypes() []const type {
    return &.{ Chrome, ChromeApp };
}

const Chrome = @This();

// Keeps the namespace's identity map anchor distinct from its embedded app,
// whose pointer would otherwise equal its own address.
_anchor: u128 = 0,
_created_at: u64 = 0,
_document_load_finished_at: u64 = 0,
_load_finished_at: u64 = 0,
_app: ChromeApp = .{},

pub fn init() Chrome {
    return .{ ._created_at = lp.datetime.milliTimestamp(.real) };
}

pub fn getApp(self: *Chrome) *ChromeApp {
    return &self._app;
}

fn ensureCreatedAt(self: *Chrome) void {
    if (self._created_at == 0) {
        self._created_at = lp.datetime.milliTimestamp(.real);
    }
}

// Chrome sets csi.onloadT and finishDocumentLoadTime before dispatching load,
// then finishLoadTime after the event.
pub fn markDocumentLoad(self: *Chrome) void {
    self._document_load_finished_at = lp.datetime.milliTimestamp(.real);
}

pub fn markLoad(self: *Chrome) void {
    self._load_finished_at = lp.datetime.milliTimestamp(.real);
}

// document.open()/close() starts a new load on the same window.
pub fn resetLoad(self: *Chrome) void {
    self._document_load_finished_at = 0;
    self._load_finished_at = 0;
}

pub fn csi(self: *Chrome, exec: *const Execution) !js.Object {
    self.ensureCreatedAt();
    const local = exec.js.local.?;
    const now = lp.datetime.milliTimestamp(.real);
    const elapsed = if (now > self._created_at) now - self._created_at else 0;
    const result = local.newObject();
    _ = try result.set("onloadT", @as(f64, @floatFromInt(self._document_load_finished_at)), .{});
    _ = try result.set("startE", @as(f64, @floatFromInt(self._created_at)), .{});
    _ = try result.set("pageT", @as(f64, @floatFromInt(elapsed)), .{});
    _ = try result.set("tran", @as(u32, 15), .{});
    return result;
}

pub fn loadTimes(self: *Chrome, exec: *const Execution) !js.Object {
    self.ensureCreatedAt();
    const local = exec.js.local.?;
    const requested = @as(f64, @floatFromInt(self._created_at)) / 1000.0;
    const document_finished = @as(f64, @floatFromInt(self._document_load_finished_at)) / 1000.0;
    const load_finished = @as(f64, @floatFromInt(self._load_finished_at)) / 1000.0;
    const result = local.newObject();
    _ = try result.set("requestTime", requested, .{});
    _ = try result.set("startLoadTime", requested, .{});
    _ = try result.set("commitLoadTime", requested, .{});
    _ = try result.set("finishDocumentLoadTime", document_finished, .{});
    _ = try result.set("finishLoadTime", load_finished, .{});
    _ = try result.set("firstPaintTime", @as(f64, 0), .{});
    _ = try result.set("firstPaintAfterLoadTime", @as(f64, 0), .{});
    _ = try result.set("navigationType", "Other", .{});
    _ = try result.set("wasFetchedViaSpdy", true, .{});
    _ = try result.set("wasNpnNegotiated", true, .{});
    _ = try result.set("npnNegotiatedProtocol", "h2", .{});
    _ = try result.set("wasAlternateProtocolAvailable", false, .{});
    _ = try result.set("connectionInfo", "h2", .{});
    return result;
}

pub const JsApi = struct {
    pub const bridge = js.Bridge(Chrome);

    pub const Meta = struct {
        pub const name = "Chrome";
        pub var class_id: bridge.ClassId = undefined;
    };

    pub const app = bridge.accessor(Chrome.getApp, null, .{});
    pub const csi = bridge.function(Chrome.csi, .{});
    pub const loadTimes = bridge.function(Chrome.loadTimes, .{});
};

// A web page without an installed extension has no chrome.runtime, only the
// app namespace Chrome keeps for legacy pages.
const ChromeApp = struct {
    // Keeps the app's address distinct from the namespace's: the identity map
    // would otherwise hand out the chrome wrapper for the app.
    _anchor: bool = false,

    // Chrome exposes both enums as own data properties of chrome.app.
    pub fn afterWrap(local: *const js.Local, handle: *const js.v8.Object) !void {
        const app = js.Object{ .local = local, .handle = handle };
        try defineEnum(local, app, "InstallState", &.{
            .{ "DISABLED", "disabled" },
            .{ "INSTALLED", "installed" },
            .{ "NOT_INSTALLED", "not_installed" },
        });
        try defineEnum(local, app, "RunningState", &.{
            .{ "CANNOT_RUN", "cannot_run" },
            .{ "READY_TO_RUN", "ready_to_run" },
            .{ "RUNNING", "running" },
        });
    }

    fn defineEnum(local: *const js.Local, target: js.Object, name: []const u8, values: []const [2][]const u8) !void {
        const obj = local.newObject();
        for (values) |kv| {
            if (try obj.set(kv[0], kv[1], .{}) == false) {
                return error.FailedToSetChromeEnum;
            }
        }
        const defined = target.defineOwnProperty(name, obj.toValue(), 0) orelse return error.JsException;
        if (defined == false) {
            return error.FailedToDefineChromeEnum;
        }
    }

    pub fn getDetails(_: *const ChromeApp) ?bool {
        return null;
    }

    pub fn getIsInstalled(_: *const ChromeApp) bool {
        return false;
    }

    pub fn installState(_: *const ChromeApp) void {}

    pub fn runningState(_: *const ChromeApp) []const u8 {
        return "cannot_run";
    }

    pub const JsApi = struct {
        pub const bridge = js.Bridge(ChromeApp);

        pub const Meta = struct {
            pub const name = "ChromeApp";
            pub var class_id: bridge.ClassId = undefined;
        };

        pub const isInstalled = bridge.property(false, .{ .template = false });
        pub const getDetails = bridge.function(ChromeApp.getDetails, .{});
        pub const getIsInstalled = bridge.function(ChromeApp.getIsInstalled, .{});
        pub const installState = bridge.function(ChromeApp.installState, .{});
        pub const runningState = bridge.function(ChromeApp.runningState, .{});

        pub const afterWrap = ChromeApp.afterWrap;
    };
};

test "WebApi: Chrome fingerprint" {
    try testing.htmlRunner("fingerprint", .{ .timeout_ms = 8000 });
}
