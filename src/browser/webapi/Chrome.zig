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

const std = @import("std");
const lp = @import("lightpanda");
const js = @import("../js/js.zig");

pub fn registerTypes() []const type {
    return &.{ Chrome, ChromeRuntime, ChromeApp, ChromeCsi, ChromeLoadTimes };
}

const Chrome = @This();

// Keeps the namespace's identity map anchor distinct from its embedded
// objects, whose pointers would otherwise equal its own address.
_anchor: u128 = 0,
_created_at: u64 = 0,
_runtime: ChromeRuntime = .{},
_app: ChromeApp = .{},
_csi: ChromeCsi = .{},
_load_times: ChromeLoadTimes = .{},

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

pub fn csi(self: *Chrome) *ChromeCsi {
    self.ensureCreatedAt();
    return &self._csi;
}

pub fn loadTimes(self: *Chrome) *ChromeLoadTimes {
    self.ensureCreatedAt();
    return &self._load_times;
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
    _pad: bool = false,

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

const ChromeCsi = struct {
    _pad: bool = false,

    fn chrome(self: *const ChromeCsi) *const Chrome {
        return @alignCast(@fieldParentPtr("_csi", self));
    }

    pub fn getOnloadT(self: *const ChromeCsi) f64 {
        return @floatFromInt(self.chrome()._created_at);
    }

    pub fn getStartE(self: *const ChromeCsi) f64 {
        return @floatFromInt(self.chrome()._created_at);
    }

    pub fn getPageT(self: *const ChromeCsi) f64 {
        return @floatFromInt(lp.datetime.milliTimestamp(.real) - self.chrome()._created_at);
    }

    pub fn getTran(_: *const ChromeCsi) u32 {
        return 15;
    }

    pub const JsApi = struct {
        pub const bridge = js.Bridge(ChromeCsi);

        pub const Meta = struct {
            pub const name = "ChromeCsi";
            pub var class_id: bridge.ClassId = undefined;
        };

        pub const onloadT = bridge.accessor(ChromeCsi.getOnloadT, null, .{});
        pub const startE = bridge.accessor(ChromeCsi.getStartE, null, .{});
        pub const pageT = bridge.accessor(ChromeCsi.getPageT, null, .{});
        pub const tran = bridge.accessor(ChromeCsi.getTran, null, .{});
    };
};

const ChromeLoadTimes = struct {
    _pad: bool = false,

    fn chrome(self: *const ChromeLoadTimes) *const Chrome {
        return @alignCast(@fieldParentPtr("_load_times", self));
    }

    fn requestedAt(self: *const ChromeLoadTimes) f64 {
        return @as(f64, @floatFromInt(self.chrome()._created_at)) / 1000.0;
    }

    fn now(_: *const ChromeLoadTimes) f64 {
        return @as(f64, @floatFromInt(lp.datetime.milliTimestamp(.real))) / 1000.0;
    }

    pub fn getRequestTime(self: *const ChromeLoadTimes) f64 {
        return self.requestedAt();
    }

    pub fn getStartLoadTime(self: *const ChromeLoadTimes) f64 {
        return self.requestedAt();
    }

    pub fn getCommitLoadTime(self: *const ChromeLoadTimes) f64 {
        return self.requestedAt();
    }

    pub fn getFinishDocumentLoadTime(self: *const ChromeLoadTimes) f64 {
        return self.now();
    }

    pub fn getFinishLoadTime(self: *const ChromeLoadTimes) f64 {
        return self.now();
    }

    pub fn getFirstPaintTime(self: *const ChromeLoadTimes) f64 {
        return self.now();
    }

    pub fn getFirstPaintAfterLoadTime(_: *const ChromeLoadTimes) f64 {
        return 0;
    }

    pub fn getNavigationType(_: *const ChromeLoadTimes) []const u8 {
        return "Other";
    }

    pub fn getWasFetchedViaSpdy(_: *const ChromeLoadTimes) bool {
        return true;
    }

    pub fn getWasNpnNegotiated(_: *const ChromeLoadTimes) bool {
        return true;
    }

    pub fn getNpnNegotiatedProtocol(_: *const ChromeLoadTimes) []const u8 {
        return "h2";
    }

    pub fn getWasAlternateProtocolAvailable(_: *const ChromeLoadTimes) bool {
        return false;
    }

    pub fn getConnectionInfo(_: *const ChromeLoadTimes) []const u8 {
        return "h2";
    }

    pub const JsApi = struct {
        pub const bridge = js.Bridge(ChromeLoadTimes);

        pub const Meta = struct {
            pub const name = "ChromeLoadTimes";
            pub var class_id: bridge.ClassId = undefined;
        };

        pub const requestTime = bridge.accessor(ChromeLoadTimes.getRequestTime, null, .{});
        pub const startLoadTime = bridge.accessor(ChromeLoadTimes.getStartLoadTime, null, .{});
        pub const commitLoadTime = bridge.accessor(ChromeLoadTimes.getCommitLoadTime, null, .{});
        pub const finishDocumentLoadTime = bridge.accessor(ChromeLoadTimes.getFinishDocumentLoadTime, null, .{});
        pub const finishLoadTime = bridge.accessor(ChromeLoadTimes.getFinishLoadTime, null, .{});
        pub const firstPaintTime = bridge.accessor(ChromeLoadTimes.getFirstPaintTime, null, .{});
        pub const firstPaintAfterLoadTime = bridge.accessor(ChromeLoadTimes.getFirstPaintAfterLoadTime, null, .{});
        pub const navigationType = bridge.accessor(ChromeLoadTimes.getNavigationType, null, .{});
        pub const wasFetchedViaSpdy = bridge.accessor(ChromeLoadTimes.getWasFetchedViaSpdy, null, .{});
        pub const wasNpnNegotiated = bridge.accessor(ChromeLoadTimes.getWasNpnNegotiated, null, .{});
        pub const npnNegotiatedProtocol = bridge.accessor(ChromeLoadTimes.getNpnNegotiatedProtocol, null, .{});
        pub const wasAlternateProtocolAvailable = bridge.accessor(ChromeLoadTimes.getWasAlternateProtocolAvailable, null, .{});
        pub const connectionInfo = bridge.accessor(ChromeLoadTimes.getConnectionInfo, null, .{});
    };
};

const ChromeApp = struct {
    _pad: bool = false,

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
