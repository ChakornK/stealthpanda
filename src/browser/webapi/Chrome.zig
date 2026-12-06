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

pub fn registerTypes() []const type {
    return &.{ Chrome, ChromeRuntime, ChromeApp };
}

const Chrome = @This();

// Keeps the namespace's identity map anchor distinct from its embedded
// objects, whose pointers would otherwise equal its own address.
_anchor: u128 = 0,
_created_at: u64 = 0,
_runtime: ChromeRuntime = .{},
_app: ChromeApp = .{},

pub fn getRuntime(self: *Chrome) *ChromeRuntime {
    return &self._runtime;
}

pub fn getApp(self: *Chrome) *ChromeApp {
    return &self._app;
}

fn ensureCreatedAt(self: *Chrome) void {
    if (self._created_at == 0) {
        self._created_at = lp.datetime.milliTimestamp(.real);
    }
}

pub fn csi(self: *Chrome, exec: *const Execution) !js.Object {
    self.ensureCreatedAt();
    const local = exec.js.local.?;
    const now = lp.datetime.milliTimestamp(.real);
    const result = local.newObject();
    _ = try result.set("onloadT", @as(f64, @floatFromInt(self._created_at)), .{});
    _ = try result.set("startE", @as(f64, @floatFromInt(self._created_at)), .{});
    _ = try result.set("pageT", @as(f64, @floatFromInt(now - self._created_at)), .{});
    _ = try result.set("tran", @as(u32, 15), .{});
    return result;
}

pub fn loadTimes(self: *Chrome, exec: *const Execution) !js.Object {
    self.ensureCreatedAt();
    const local = exec.js.local.?;
    const requested = @as(f64, @floatFromInt(self._created_at)) / 1000.0;
    const now = @as(f64, @floatFromInt(lp.datetime.milliTimestamp(.real))) / 1000.0;
    const result = local.newObject();
    _ = try result.set("requestTime", requested, .{});
    _ = try result.set("startLoadTime", requested, .{});
    _ = try result.set("commitLoadTime", requested, .{});
    _ = try result.set("finishDocumentLoadTime", now, .{});
    _ = try result.set("finishLoadTime", now, .{});
    _ = try result.set("firstPaintTime", now, .{});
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

    pub const runtime = bridge.accessor(Chrome.getRuntime, null, .{});
    pub const app = bridge.accessor(Chrome.getApp, null, .{});
    pub const csi = bridge.function(Chrome.csi, .{});
    pub const loadTimes = bridge.function(Chrome.loadTimes, .{});
};

const ChromeRuntime = struct {
    // Keeps the object's address distinct from a sibling's: two zero-sized
    // embedded objects at one offset would share an address in the identity
    // map and be handed the same wrapper.
    _anchor: bool = false,

    pub fn connect(_: *const ChromeRuntime) void {}
    pub fn sendMessage(_: *const ChromeRuntime) void {}

    pub const JsApi = struct {
        pub const bridge = js.Bridge(ChromeRuntime);

        pub const Meta = struct {
            pub const name = "ChromeRuntime";
            pub var class_id: bridge.ClassId = undefined;
        };

        pub const connect = bridge.function(ChromeRuntime.connect, .{ .noop = true });
        pub const sendMessage = bridge.function(ChromeRuntime.sendMessage, .{ .noop = true });
        pub const id = bridge.property(null, .{ .template = false });
    };
};

const ChromeApp = struct {
    // Keeps the object's address distinct from a sibling's: two zero-sized
    // embedded objects at one offset would share an address in the identity
    // map and be handed the same wrapper.
    _anchor: bool = false,

    pub fn getDetails(_: *const ChromeApp) ?bool {
        return null;
    }

    pub fn getIsInstalled(_: *const ChromeApp) bool {
        return false;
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
    };
};
