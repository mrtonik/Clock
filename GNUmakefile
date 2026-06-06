include $(GNUSTEP_MAKEFILES)/common.make

GNUSTEP_INSTALLATION_DOMAIN = SYSTEM

APP_NAME = Clock
PACKAGE_NAME = Clock
VERSION = 0.1
Clock_PRINCIPAL_CLASS = NSApplication
Clock_APPLICATION_ICON = Clock.tiff

# Shared (language-independent) resources. CountryNames/CityNames are localized
# (Clock_LOCALIZED_RESOURCE_FILES below); TZCountries is the shared tz->ISO map.
Clock_RESOURCE_FILES = \
    Clock.tiff \
    TZCountries.plist

# Localizations: each <Language>.lproj holds Localizable.strings + the per-language
# CountryNames/CityNames lists. Language follows the user's NSLanguages; English base.
Clock_LANGUAGES = English German French Spanish
Clock_LOCALIZED_RESOURCE_FILES = \
    Localizable.strings \
    CountryNames.plist \
    CityNames.plist

Clock_HEADER_FILES = \
    AppDelegate.h \
    AddCityPanel.h \
    AlarmCell.h \
    AlarmController.h \
    AlarmEditPanel.h \
    AlarmEntry.h \
    AlarmScheduleFormat.h \
    AlarmSection.h \
    AlarmStore.h \
    AppMetrics.h \
    CityDatabase.h \
    ClockFaceView.h \
    ClockMenuTags.h \
    ClockSection.h \
    ClockSounds.h \
    ClockUI.h \
    StopwatchController.h \
    StopwatchFormat.h \
    StopwatchLap.h \
    StopwatchSection.h \
    TimerController.h \
    TimerField.h \
    TimerFormat.h \
    TimerSection.h \
    WorldClockCityCell.h \
    WorldClockController.h \
    WorldClockEntry.h \
    WorldClockFormat.h \
    WorldClockStore.h \
    WorldClockTableView.h \
    WorldClockTimeCell.h

Clock_OBJC_FILES = \
    main.m \
    AppDelegate.m \
    AddCityPanel.m \
    AlarmCell.m \
    AlarmController.m \
    AlarmEditPanel.m \
    AlarmEntry.m \
    AlarmScheduleFormat.m \
    AlarmStore.m \
    CityDatabase.m \
    ClockFaceView.m \
    ClockSounds.m \
    ClockUI.m \
    StopwatchController.m \
    StopwatchFormat.m \
    StopwatchLap.m \
    TimerController.m \
    TimerField.m \
    TimerFormat.m \
    WorldClockCityCell.m \
    WorldClockController.m \
    WorldClockEntry.m \
    WorldClockFormat.m \
    WorldClockStore.m \
    WorldClockTableView.m \
    WorldClockTimeCell.m

-include GNUmakefile.preamble
include $(GNUSTEP_MAKEFILES)/application.make
-include GNUmakefile.postamble
