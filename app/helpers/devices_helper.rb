module DevicesHelper
  BROWSERS = [ [ /Edg(e|A|iOS)?\//, "Edge" ], [ /SamsungBrowser\//, "Samsung Internet" ], [ /OPR\/|Opera/, "Opera" ],
               [ /Firefox\/|FxiOS\//, "Firefox" ], [ /Chrome\/|CriOS\//, "Chrome" ], [ /Safari\//, "Safari" ] ].freeze
  SYSTEMS = [ [ /iPhone/, "iPhone" ], [ /iPad/, "iPad" ], [ /Android/, "Android" ], [ /Windows/, "Windows" ],
              [ /Mac OS X|Macintosh/, "Mac" ], [ /CrOS/, "ChromeOS" ], [ /Linux/, "Linux" ] ].freeze

  # A plain name for a sign-in from its browser's user agent, e.g. "Safari on
  # iPhone". Only what the browser sent when signing in; nothing is looked up.
  # (An iPad's Safari says it is a Mac, so it shows as one.)
  def device_name(user_agent)
    browser = BROWSERS.find { |pattern, _| user_agent.to_s.match?(pattern) }&.last
    system = SYSTEMS.find { |pattern, _| user_agent.to_s.match?(pattern) }&.last
    return t("devices.unknown") unless browser || system
    return browser || system unless browser && system

    t("devices.browser_on_system", browser: browser, system: system)
  end
end
