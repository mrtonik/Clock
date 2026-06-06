// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

// The system alert-sound library (/System/Library/Sounds — the sanctioned
// absolute path). Shared by any section that lets the user pick a sound.
@interface ClockSounds : NSObject

// Sorted base names of the .wav files (e.g. "Glass"), case-insensitively ordered.
+ (NSArray *)systemSoundNames;

// Absolute path to a named sound's .wav file. No existence check.
+ (NSString *)pathForSoundNamed:(NSString *)name;

// Whether NSSound can actually produce output in this runtime: YES iff a sound
// sink (GSSoundSink) bundle loads from some GNUstep domain AND a source can decode
// a system sound. The result is cached (plug-ins load once per process). When NO,
// the app should skip playback and degrade silently. See planning.html §16.
+ (BOOL)outputAvailable;

@end
