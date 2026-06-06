// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

// One selectable city: a prettified "City, Country" label for a time zone.
@interface CityRecord : NSObject
{
  NSString *_displayName;
  NSString *_timeZoneName;
}
@property (copy) NSString *displayName;
@property (copy) NSString *timeZoneName;
- (id)initWithDisplayName:(NSString *)displayName timeZoneName:(NSString *)tzName;
@end

// The full time-zone list (from +[NSTimeZone knownTimeZoneNames]), prettified to
// "City, Country" and searchable. The tz->ISO map (TZCountries.plist, from IANA
// zone1970.tab) is language-independent; the city and country name lists
// (CityNames.plist, CountryNames.plist) are per-language resources resolved from
// the user's .lproj.
@interface CityDatabase : NSObject
{
  NSArray *_allCities;
  NSDictionary *_countryCodes;   // tz name -> ISO country code (shared)
  NSDictionary *_countryNames;   // ISO code -> localized country name (.lproj)
  NSDictionary *_cityNames;      // tz name -> localized city name (.lproj)
}

+ (CityDatabase *)sharedDatabase;

// All cities, sorted by display name.
- (NSArray *)allCities;

// Cities whose display name or time-zone name contains the query
// (case- and diacritic-insensitive). Empty query returns all cities.
- (NSArray *)citiesMatching:(NSString *)query;

// Prettify a single time-zone name to "City, Country".
+ (NSString *)displayNameForTimeZoneName:(NSString *)tzName;

@end
