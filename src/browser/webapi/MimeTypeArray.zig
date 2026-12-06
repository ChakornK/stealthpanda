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

// Keeps the array's identity map anchor distinct from its embedded MIME
// objects, whose first pointer would otherwise equal its own address.
_anchor: u128 = 0,

// Chrome gives the array its own MimeType objects, separate from the ones each
// Plugin exposes. Navigator binds the array so both report the PDF viewer as
// their enabled plugin.
_application_pdf: PluginArray.MimeType = .{ ._type = "application/pdf" },
_text_pdf: PluginArray.MimeType = .{ ._type = "text/pdf" },

pub fn bind(self: *MimeTypeArray, plugins: *PluginArray) void {
    const pdf_viewer = plugins.getAtIndex(0) orelse return;
    self._application_pdf._enabled_plugin = pdf_viewer;
    self._text_pdf._enabled_plugin = pdf_viewer;
}

pub fn getLength(_: *const MimeTypeArray) u32 {
    return 2;
}

pub fn getAtIndex(self: *const MimeTypeArray, index: usize) ?*PluginArray.MimeType {
    return switch (index) {
        0 => @constCast(&self._application_pdf),
        1 => @constCast(&self._text_pdf),
        else => null,
    };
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

pub fn getItem(self: *const MimeTypeArray, index: i32) ?*PluginArray.MimeType {
    if (index < 0) {
        return null;
    }
    return self.getAtIndex(@intCast(index));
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

    pub const item = bridge.function(MimeTypeArray.getItem, .{});

    pub const namedItem = bridge.function(MimeTypeArray.getByName, .{});
    pub const symbol_iterator = bridge.iterator(MimeTypeArray.values, .{});
};
