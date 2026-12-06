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
const js = @import("../js/js.zig");
const Frame = @import("../Frame.zig");
const GenericIterator = @import("collections/iterator.zig").Entry;
const PluginArray = @import("PluginArray.zig");

pub fn registerTypes() []const type {
    return &.{ MimeTypeArray, ValueIterator };
}

const MimeTypeArray = @This();

// Navigator binds this to its plugin array, so a MIME type's enabledPlugin
// is the same Plugin object navigator.plugins exposes.
_plugins: ?*PluginArray = null,

pub fn bind(self: *MimeTypeArray, plugins: *PluginArray) void {
    self._plugins = plugins;
}

pub fn getLength(_: *const MimeTypeArray) u32 {
    return 2;
}

pub fn getAtIndex(self: *const MimeTypeArray, index: usize) ?*PluginArray.MimeType {
    if (self._plugins) |plugins| {
        return plugins.mimeTypeAt(index);
    }
    return null;
}

pub fn getByName(self: *const MimeTypeArray, name: []const u8) ?*PluginArray.MimeType {
    if (std.mem.eql(u8, name, "application/pdf")) {
        return self.getAtIndex(0);
    }
    if (std.mem.eql(u8, name, "text/pdf")) {
        return self.getAtIndex(1);
    }
    return null;
}

fn hasName(self: *const MimeTypeArray, name: []const u8) !u32 {
    if (self.getByName(name) == null) {
        return error.NotHandled;
    }
    return js.v8.None;
}

fn values(self: *const MimeTypeArray, frame: *Frame) !*ValueIterator {
    return .init(.{ .mime_types = self }, frame);
}

const ValueIterator = GenericIterator(Iterator, null);

const Iterator = struct {
    index: usize = 0,
    mime_types: *const MimeTypeArray,

    pub fn next(self: *Iterator, _: *Frame) ?*PluginArray.MimeType {
        const mime_type = self.mime_types.getAtIndex(self.index) orelse return null;
        self.index += 1;
        return mime_type;
    }
};

pub const JsApi = struct {
    pub const bridge = js.Bridge(MimeTypeArray);

    pub const Meta = struct {
        pub const name = "MimeTypeArray";
        pub var class_id: bridge.ClassId = undefined;
    };

    pub const length = bridge.accessor(MimeTypeArray.getLength, null, .{});
    pub const @"[int]" = bridge.indexed(MimeTypeArray.getAtIndex, null, .{ .null_as_undefined = true });
    pub const @"[str]" = bridge.namedIndexed(MimeTypeArray.getByName, null, null, null, hasName, .{ .null_as_undefined = true });

    pub const item = bridge.function(struct {
        fn wrap(self: *const MimeTypeArray, index: i32) ?*PluginArray.MimeType {
            if (index < 0) {
                return null;
            }
            return self.getAtIndex(@intCast(index));
        }
    }.wrap, .{});

    pub const namedItem = bridge.function(MimeTypeArray.getByName, .{});
    pub const symbol_iterator = bridge.iterator(MimeTypeArray.values, .{});
};
