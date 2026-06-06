// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "CityDatabase.h"

@implementation CityRecord

@synthesize displayName = _displayName;
@synthesize timeZoneName = _timeZoneName;

- (id)initWithDisplayName:(NSString *)displayName timeZoneName:(NSString *)tzName {
  self = [super init];
  if (self) {
    _displayName = [displayName copy];
    _timeZoneName = [tzName copy];
  }
  return self;
}

- (void)dealloc {
  [_displayName release];
  [_timeZoneName release];
  [super dealloc];
}

@end

@implementation CityDatabase

+ (CityDatabase *)sharedDatabase {
  static CityDatabase *shared = nil;
  if (shared == nil) {
    shared = [[CityDatabase alloc] init];
  }
  return shared;
}

// dictionaryWithContentsOfFile: reads the file as the C-string encoding
// (Latin-1 under a POSIX locale) before parsing, which mangles UTF-8 names
// like "Côte d'Ivoire". Load the bytes and parse them as UTF-8 explicitly.
static NSDictionary *LoadPlist(NSString *resource) {
  NSString *path = [[NSBundle mainBundle] pathForResource:resource ofType:@"plist"];
  NSData *data = [NSData dataWithContentsOfFile:path];
  if (data == nil) {
    return nil;
  }
  id plist = [NSPropertyListSerialization propertyListWithData:data
                                                       options:0
                                                        format:NULL
                                                         error:NULL];
  return [plist isKindOfClass:[NSDictionary class]] ? plist : nil;
}

- (id)init {
  self = [super init];
  if (self) {
    _countryCodes = [LoadPlist(@"TZCountries") retain];
    // CountryNames/CityNames are per-language: pathForResource: resolves them
    // from the user's .lproj automatically.
    _countryNames = [LoadPlist(@"CountryNames") retain];
    _cityNames = [LoadPlist(@"CityNames") retain];
    [self buildCities];
  }
  return self;
}

- (void)dealloc {
  [_allCities release];
  [_countryCodes release];
  [_countryNames release];
  [_cityNames release];
  [super dealloc];
}

// Split "America/New_York" -> city "New York"; "Etc/GMT" stays "GMT".
static NSString *CityComponent(NSString *tzName) {
  NSArray *parts = [tzName componentsSeparatedByString:@"/"];
  NSString *last = [parts lastObject];
  return [last stringByReplacingOccurrencesOfString:@"_" withString:@" "];
}

// First path component as a region fallback when no country is known.
static NSString *RegionFallback(NSString *tzName) {
  NSArray *parts = [tzName componentsSeparatedByString:@"/"];
  NSString *first = [parts objectAtIndex:0];
  return [first stringByReplacingOccurrencesOfString:@"_" withString:@" "];
}

// Lowercase and strip diacritics so an ASCII query ("cote") matches accented
// names ("Côte"). NSDiacriticInsensitiveSearch is unimplemented on this
// GNUstep (every such search returns NSNotFound), so fold manually: decompose
// to base + combining marks, then drop the combining marks (U+0300–U+036F).
static NSString *FoldString(NSString *s) {
  NSString *d = [s decomposedStringWithCanonicalMapping];
  NSUInteger n = [d length];
  NSMutableString *out = [NSMutableString stringWithCapacity:n];
  for (NSUInteger i = 0; i < n; i++) {
    unichar c = [d characterAtIndex:i];
    if (c >= 0x0300 && c <= 0x036F) {
      continue;
    }
    [out appendFormat:@"%C", c];
  }
  return [out lowercaseString];
}

- (NSString *)displayNameForTimeZoneName:(NSString *)tzName {
  // City: the per-language list (full tz->city map); fall back to the tz-derived
  // name for any zone the list doesn't cover.
  NSString *city = [_cityNames objectForKey:tzName];
  if ([city length] == 0) {
    city = CityComponent(tzName);
  }
  // Country: the per-language CountryNames list keyed by ISO code (CLDR's
  // NSLocale displayNameForKey: returns empty on this runtime, so it isn't used).
  NSString *code = [_countryCodes objectForKey:tzName];
  NSString *country = ([code length] > 0) ? [_countryNames objectForKey:code] : nil;
  if ([country length] == 0) {
    country = RegionFallback(tzName);
  }
  return [NSString stringWithFormat:@"%@, %@", city, country];
}

+ (NSString *)displayNameForTimeZoneName:(NSString *)tzName {
  return [[self sharedDatabase] displayNameForTimeZoneName:tzName];
}

- (void)buildCities {
  NSArray *names = [NSTimeZone knownTimeZoneNames];
  // Show only canonical zones that map to a country. This drops the legacy
  // backward-compat aliases (US/Alaska, Canada/*, Brazil/*), bare offsets
  // (GMT+5, Etc/GMT*), abbreviations (CET, EST) and single-name links
  // (Cuba, Japan, …) — they have no country and would duplicate or clutter
  // the picker. When the country map is unavailable, fall back to all zones.
  BOOL filter = ([_countryCodes count] > 0);
  NSMutableArray *cities = [NSMutableArray arrayWithCapacity:[names count]];
  NSEnumerator *e = [names objectEnumerator];
  NSString *tzName;
  while ((tzName = [e nextObject]) != nil) {
    if (filter && [_countryCodes objectForKey:tzName] == nil) {
      continue;
    }
    NSString *display = [self displayNameForTimeZoneName:tzName];
    CityRecord *rec = [[CityRecord alloc] initWithDisplayName:display timeZoneName:tzName];
    [cities addObject:rec];
    [rec release];
  }
  [cities sortUsingComparator:^NSComparisonResult(id a, id b) {
    return [[a displayName] localizedCaseInsensitiveCompare:[b displayName]];
  }];
  _allCities = [cities copy];
}

- (NSArray *)allCities {
  return _allCities;
}

- (NSArray *)citiesMatching:(NSString *)query {
  if ([query length] == 0) {
    return _allCities;
  }
  NSString *needle = FoldString(query);
  NSMutableArray *matches = [NSMutableArray array];
  NSEnumerator *e = [_allCities objectEnumerator];
  CityRecord *rec;
  while ((rec = [e nextObject]) != nil) {
    if ([FoldString([rec displayName]) rangeOfString:needle].location != NSNotFound ||
        [FoldString([rec timeZoneName]) rangeOfString:needle].location != NSNotFound) {
      [matches addObject:rec];
    }
  }
  return matches;
}

@end
