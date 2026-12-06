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

const Config = @import("../../Config.zig");
const js = @import("../js/js.zig");
const Execution = js.Execution;

const NavigatorUAData = @This();

_pad: bool = false,

const Brand = struct {
    brand: []const u8,
    version: []const u8,
};

fn getBrands(_: *const NavigatorUAData) []const Brand {
    return brandList(false);
}

fn getMobile(_: *const NavigatorUAData) bool {
    return false;
}

fn getPlatform(_: *const NavigatorUAData) []const u8 {
    return uaPlatform();
}

pub fn toJSON(_: *const NavigatorUAData) struct {
    brands: []const Brand,
    mobile: bool,
    platform: []const u8,
} {
    return .{
        .mobile = false,
        .brands = brandList(false),
        .platform = uaPlatform(),
    };
}

fn getHighEntropyValues(_: *const NavigatorUAData, hints: []const []const u8, exec: *const Execution) !js.Promise {
    const local = exec.js.local.?;
    const result = local.newObject();
    _ = try result.set("brands", brandList(false), .{});
    _ = try result.set("mobile", false, .{});
    _ = try result.set("platform", uaPlatform(), .{});

    // Chrome returns the requested hints only. Unknown names are ignored.
    for (hints) |hint| {
        if (std.mem.eql(u8, hint, "architecture")) {
            _ = try result.set("architecture", uaArchitecture(), .{});
        } else if (std.mem.eql(u8, hint, "bitness")) {
            _ = try result.set("bitness", uaBitness(), .{});
        } else if (std.mem.eql(u8, hint, "model")) {
            _ = try result.set("model", "", .{});
        } else if (std.mem.eql(u8, hint, "platformVersion")) {
            _ = try result.set("platformVersion", platformVersion(), .{});
        } else if (std.mem.eql(u8, hint, "uaFullVersion")) {
            _ = try result.set("uaFullVersion", Config.HttpHeaders.chrome_full_version, .{});
        } else if (std.mem.eql(u8, hint, "fullVersionList")) {
            _ = try result.set("fullVersionList", brandList(true), .{});
        } else if (std.mem.eql(u8, hint, "wow64")) {
            _ = try result.set("wow64", false, .{});
        } else if (std.mem.eql(u8, hint, "formFactors")) {
            _ = try result.set("formFactors", [_][]const u8{"Desktop"}, .{});
        }
    }

    return local.resolvePromise(result);
}

/// Brands carry the major version; `fullVersionList` carries the full one.
fn brandList(comptime full_version: bool) []const Brand {
    const out = comptime blk: {
        const src = &Config.HttpHeaders.brands;
        var arr: [src.len]Brand = undefined;
        for (src, 0..) |b, i| {
            arr[i] = .{
                .brand = b.brand,
                .version = if (full_version) b.full_version else b.version,
            };
        }
        const final = arr;
        break :blk final;
    };
    return &out;
}

fn uaPlatform() []const u8 {
    return "Windows";
}

// The user agent reports Windows x64, whatever the host.
fn uaArchitecture() []const u8 {
    return "x86";
}

fn uaBitness() []const u8 {
    return "64";
}

/// Matches the `Windows NT 10.0` in the user agent.
fn platformVersion() []const u8 {
    return "10.0.0";
}

pub const JsApi = struct {
    pub const bridge = js.Bridge(NavigatorUAData);

    pub const Meta = struct {
        pub const name = "NavigatorUAData";
        pub var class_id: bridge.ClassId = undefined;
        pub const empty_with_no_proto = true;
    };

    pub const brands = bridge.accessor(NavigatorUAData.getBrands, null, .{});
    pub const mobile = bridge.accessor(NavigatorUAData.getMobile, null, .{});
    pub const platform = bridge.accessor(NavigatorUAData.getPlatform, null, .{});
    pub const toJSON = bridge.function(NavigatorUAData.toJSON, .{});
    pub const getHighEntropyValues = bridge.function(NavigatorUAData.getHighEntropyValues, .{});
};
