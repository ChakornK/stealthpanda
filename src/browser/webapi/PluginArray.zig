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

pub fn registerTypes() []const type {
    return &.{ PluginArray, Plugin, MimeType, ValueIterator };
}

const PluginArray = @This();

// Keeps the array's identity map anchor distinct from its embedded
// plugins, whose pointers would otherwise equal its own address.
_anchor: u128 = 0,

// The PDF viewer entries Chrome exposes on every desktop build.
_plugins: [5]Plugin = .{
    .{ .name = "PDF Viewer" },
    .{ .name = "Chrome PDF Viewer" },
    .{ .name = "Chromium PDF Viewer" },
    .{ .name = "Microsoft Edge PDF Viewer" },
    .{ .name = "WebKit built-in PDF" },
},

pub fn getLength(_: *const PluginArray) u32 {
    return 5;
}

pub fn getAtIndex(self: *const PluginArray, index: usize) ?*Plugin {
    if (index >= self._plugins.len) {
        return null;
    }
    return @constCast(&self._plugins[index]);
}

pub fn getByName(self: *const PluginArray, name: []const u8) ?*Plugin {
    for (&self._plugins) |*plugin| {
        if (std.mem.eql(u8, plugin.name, name)) {
            return @constCast(plugin);
        }
    }
    return null;
}

pub fn mimeTypeAt(self: *const PluginArray, index: usize) ?*MimeType {
    return self._plugins[0].mimeAt(index);
}

pub fn refresh(_: *const PluginArray) void {}

fn values(self: *const PluginArray, frame: *Frame) !*ValueIterator {
    return .init(.{ .plugins = self }, frame);
}

const ValueIterator = GenericIterator(Iterator, null);

const Iterator = struct {
    index: usize = 0,
    plugins: *const PluginArray,

    pub fn next(self: *Iterator, _: *Frame) ?*Plugin {
        const plugin = self.plugins.getAtIndex(self.index) orelse return null;
        self.index += 1;
        return plugin;
    }
};

const Plugin = struct {
    name: []const u8,
    description: []const u8 = "Portable Document Format",
    filename: []const u8 = "internal-pdf-viewer",
    _mime_application_pdf: MimeType = .{ ._type = "application/pdf" },
    _mime_text_pdf: MimeType = .{ ._type = "text/pdf", ._kind = .text_pdf },

    fn mimeAt(self: *const Plugin, index: usize) ?*MimeType {
        return switch (index) {
            0 => @constCast(&self._mime_application_pdf),
            1 => @constCast(&self._mime_text_pdf),
            else => null,
        };
    }

    pub fn getName(self: *const Plugin) []const u8 {
        return self.name;
    }

    pub fn getDescription(self: *const Plugin) []const u8 {
        return self.description;
    }

    pub fn getFilename(self: *const Plugin) []const u8 {
        return self.filename;
    }

    pub fn getItem(self: *const Plugin, index: i32) ?*MimeType {
        if (index < 0) {
            return null;
        }
        return self.mimeAt(@intCast(index));
    }

    pub fn getAtIndex(self: *const Plugin, index: usize) ?*MimeType {
        return self.mimeAt(index);
    }

    pub const JsApi = struct {
        pub const bridge = js.Bridge(Plugin);

        pub const Meta = struct {
            pub const name = "Plugin";
            pub var class_id: bridge.ClassId = undefined;
        };

        pub const name = bridge.accessor(Plugin.getName, null, .{});
        pub const description = bridge.accessor(Plugin.getDescription, null, .{});
        pub const filename = bridge.accessor(Plugin.getFilename, null, .{});
        pub const length = bridge.property(2, .{ .template = false });
        pub const item = bridge.function(Plugin.getItem, .{});
        pub const @"[int]" = bridge.indexed(Plugin.getAtIndex, null, .{ .null_as_undefined = true });
    };
};

pub const MimeType = struct {
    _type: []const u8 = "application/pdf",
    _description: []const u8 = "Portable Document Format",
    _suffixes: []const u8 = "pdf",
    _kind: Kind = .application_pdf,

    const Kind = enum { application_pdf, text_pdf };

    pub fn getType(self: *const MimeType) []const u8 {
        return self._type;
    }

    pub fn getDescription(self: *const MimeType) []const u8 {
        return self._description;
    }

    pub fn getSuffixes(self: *const MimeType) []const u8 {
        return self._suffixes;
    }

    pub fn getEnabledPlugin(self: *const MimeType) *Plugin {
        const plugin: *const Plugin = switch (self._kind) {
            .application_pdf => @fieldParentPtr("_mime_application_pdf", self),
            .text_pdf => @fieldParentPtr("_mime_text_pdf", self),
        };
        return @constCast(plugin);
    }

    pub const JsApi = struct {
        pub const bridge = js.Bridge(MimeType);

        pub const Meta = struct {
            pub const name = "MimeType";
            pub var class_id: bridge.ClassId = undefined;
        };

        pub const @"type" = bridge.accessor(MimeType.getType, null, .{});
        pub const description = bridge.accessor(MimeType.getDescription, null, .{});
        pub const suffixes = bridge.accessor(MimeType.getSuffixes, null, .{});
        pub const enabledPlugin = bridge.accessor(MimeType.getEnabledPlugin, null, .{});
    };
};

fn hasName(self: *const PluginArray, name: []const u8) !u32 {
    if (self.getByName(name) == null) {
        return error.NotHandled;
    }
    return js.v8.None;
}

pub const JsApi = struct {
    pub const bridge = js.Bridge(PluginArray);

    pub const Meta = struct {
        pub const name = "PluginArray";
        pub var class_id: bridge.ClassId = undefined;
    };

    pub const length = bridge.accessor(PluginArray.getLength, null, .{});
    pub const refresh = bridge.function(PluginArray.refresh, .{});
    pub const @"[int]" = bridge.indexed(PluginArray.getAtIndex, null, .{ .null_as_undefined = true });
    pub const @"[str]" = bridge.namedIndexed(PluginArray.getByName, null, null, null, hasName, .{ .null_as_undefined = true });

    pub const item = bridge.function(struct {
        fn wrap(self: *const PluginArray, index: i32) ?*Plugin {
            if (index < 0) {
                return null;
            }
            return self.getAtIndex(@intCast(index));
        }
    }.wrap, .{});

    pub const namedItem = bridge.function(PluginArray.getByName, .{});
    pub const symbol_iterator = bridge.iterator(PluginArray.values, .{});
};
