// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "ClockSounds.h"

#import <AppKit/AppKit.h>
#import <GNUstepGUI/GSSoundSink.h>

static NSString *const SoundsDir = @"/System/Library/Sounds";

@implementation ClockSounds

+ (NSArray *)systemSoundNames {
  NSArray *files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:SoundsDir
                                                                       error:NULL];
  NSMutableArray *names = [NSMutableArray array];
  NSEnumerator *e = [files objectEnumerator];
  NSString *file;
  while ((file = [e nextObject]) != nil) {
    if ([[file pathExtension] isEqualToString:@"wav"]) {
      [names addObject:[file stringByDeletingPathExtension]];
    }
  }
  [names sortUsingSelector:@selector(caseInsensitiveCompare:)];
  return names;
}

+ (NSString *)pathForSoundNamed:(NSString *)name {
  if ([name length] == 0) {
    return nil;
  }
  return [[SoundsDir stringByAppendingPathComponent:name]
      stringByAppendingPathExtension:@"wav"];
}

+ (BOOL)outputAvailable {
  // Cached: NSSound loads its plug-ins once per process, so re-probing can't
  // change the answer within a launch.
  static int cached = -1;
  if (cached >= 0) {
    return (BOOL)cached;
  }

  // Sink: mirror NSSound's own discovery — scan every GNUstep domain's
  // Library/Bundles for a *.nssound whose principal class is a GSSoundSink.
  // This set is exactly System/Local/Network/User and never /usr/local/GNUstep
  // (not a GNUstep domain). Loading the bundle also proves its deps (libao)
  // resolve — stronger than matching a file name.
  BOOL haveSink = NO;
  NSFileManager *fm = [NSFileManager defaultManager];
  NSArray *libDirs =
      NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSAllDomainsMask, YES);
  NSEnumerator *de = [libDirs objectEnumerator];
  NSString *lib;
  while (!haveSink && (lib = [de nextObject]) != nil) {
    NSString *bundlesDir = [lib stringByAppendingPathComponent:@"Bundles"];
    NSEnumerator *be = [[fm contentsOfDirectoryAtPath:bundlesDir error:NULL] objectEnumerator];
    NSString *name;
    while ((name = [be nextObject]) != nil) {
      if (![[name pathExtension] isEqualToString:@"nssound"]) {
        continue;
      }
      Class principal = [[NSBundle bundleWithPath:
          [bundlesDir stringByAppendingPathComponent:name]] principalClass];
      if (principal != Nil && [principal conformsToProtocol:@protocol(GSSoundSink)]) {
        haveSink = YES;
        break;
      }
    }
  }

  // Source: a non-nil NSSound from a real system sound proves some GSSoundSource
  // decoded it (silent — no -play). Covers the exact decode path we'd use.
  BOOL haveSource = NO;
  NSArray *names = [self systemSoundNames];
  if ([names count] > 0) {
    NSSound *probe = [[NSSound alloc]
        initWithContentsOfFile:[self pathForSoundNamed:[names objectAtIndex:0]]
                   byReference:NO];
    haveSource = (probe != nil);
    [probe release];
  }

  cached = (haveSink && haveSource) ? 1 : 0;
  return (BOOL)cached;
}

@end
