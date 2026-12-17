const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const t = target.result;

    const upstream = b.dependency("upstream", .{});

    const config_h = b.addConfigHeader(.{ .style = .blank }, .{
        ._GNU_SOURCE = true,
        .CONFIG_VERSION = "2026-06-04",
        .CONFIG_TEMPORAL_INTL = true,
        .DHAVE_CLOSEFROM = true,
        .__USE_MINGW_ANSI_STDIO = if (t.os.tag == .windows) true else null,
    });

    const lib = b.addLibrary(.{
        .name = "quickjs",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    lib.root_module.addConfigHeader(config_h);
    lib.root_module.addIncludePath(upstream.path("intl"));
    lib.root_module.addIncludePath(upstream.path("temporal"));
    lib.root_module.addCSourceFiles(.{
        .root = upstream.path("."),
        .files = &quickjs_sources,
        .flags = &.{"-includeconfig.h"},
    });
    lib.installHeader(upstream.path("quickjs.h"), "quickjs.h");
    lib.installHeader(upstream.path("quickjs-libc.h"), "quickjs-libc.h");
    b.installArtifact(lib);

    const qjsc = b.addExecutable(.{
        .name = "qjsc",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    qjsc.root_module.addConfigHeader(config_h);
    qjsc.root_module.addCSourceFile(.{
        .file = upstream.path("qjsc.c"),
        .flags = &.{"-includeconfig.h"},
    });
    qjsc.root_module.linkLibrary(lib);

    const repl_gen = b.addRunArtifact(qjsc);
    repl_gen.addArgs(&.{ "-s", "-c", "-o" });
    const repl_path = repl_gen.addOutputFileArg2("repl.c", .{});
    repl_gen.addArg("-m");
    repl_gen.addFileArg2(upstream.path("repl.js"), .{});

    const qjs = b.addExecutable(.{
        .name = "qjs",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    qjs.root_module.addConfigHeader(config_h);
    qjs.root_module.linkLibrary(lib);
    qjs.root_module.addCSourceFile(.{
        .file = upstream.path("qjs.c"),
        .flags = &.{"-includeconfig.h"},
    });
    qjs.root_module.addCSourceFile(.{ .file = repl_path });
    b.installArtifact(qjs);
}

const quickjs_sources = [_][]const u8{
    "quickjs.c",
    "dtoa.c",
    "libregexp.c",
    "libunicode.c",
    "cutils.c",
    "quickjs-libc.c",

    "intl/intl.c",
    "intl/locale.c",
    "intl/locale-data.c",
    "intl/numberformat.c",
    "intl/collator.c",
    "intl/datetimeformat.c",
    "intl/pluralrules.c",
    "intl/listformat.c",
    "intl/relativetimeformat.c",
    "intl/displaynames.c",
    "intl/segmenter.c",
    "intl/durationformat.c",

    "temporal/temporal.c",
    "temporal/instant.c",
    "temporal/duration.c",
    "temporal/plaintime.c",
    "temporal/now.c",
    "temporal/plaindate.c",
    "temporal/plaindatetime.c",
    "temporal/plainyearmonth.c",
    "temporal/plainmonthday.c",
    "temporal/zoneddatetime.c",
    "temporal/calendar.c",
    "temporal/timezone.c",
    "temporal/tzdata_generated.c",
};
