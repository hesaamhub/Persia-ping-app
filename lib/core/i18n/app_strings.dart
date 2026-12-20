class AppStrings {
  final bool fa;
  const AppStrings(this.fa);

  String get appName => 'Persia Ping';

  // Onboarding (5-Step Preview Flow)
  String get onboardingTitle1 => fa
      ? 'اینترنت آزاد و پایدار، ساخته شده برای ایران'
      : 'Fast, Unstoppable Internet Built for You';
  String get onboardingBody1 => fa
      ? '۳ روز تست رایگان روزی ۱ گیگابایت، و پس از آن روزی ۱۰۰ مگابایت رایگان همیشگی — بدون پرداخت هیچ هزینه‌ای.'
      : '3 days free with 1 GB/day, then 100 MB/day free forever — completely free.';
  String get onboardingTitle2 =>
      fa ? 'امنیت شما اولویت ماست' : 'Your Security Is Our Priority';
  String get onboardingBody2 => fa
      ? 'حفاظت از ترافیک و حریم خصوصی در هر شبکه با رمزنگاری مدرن و هسته امن sing-box.'
      : 'Protecting your traffic and privacy on every network with modern sing-box encryption.';
  String get onboardingTitle3 =>
      fa ? 'شروع با ۳ روز تست رایگان' : 'Start with a 3-Day Free Trial';
  String get onboardingBody3 => fa
      ? 'روزانه ۱ گیگابایت ترافیک رایگان در ۳ روز اول، و سپس ۱۰۰ مگابایت سهمیه روزانه رایگان.'
      : 'Enjoy 1 GB/day free during your first 3 days, plus 100 MB/day free allowance after.';

  String get onboardingHeroCta =>
      fa ? 'شروع تنظیم اختصاصی' : 'Personalize My VPN';
  String get onboardingBuildRouteCta =>
      fa ? 'ساخت مسیر اختصاصی من' : 'Build My Custom Route';
  String get onboardingFinishCta =>
      fa ? 'ورود و اتصال با تنظیمات من' : 'Sign In & Apply My Setup';
  String get onboardingSecurityLine1 => fa ? 'امنیت شما' : 'Your Security';
  String get onboardingSecurityWordA => fa ? 'اولویت' : 'Is Our';
  String get onboardingSecurityWordB => fa ? 'ماست' : 'Priority';
  String get onboardingBrowserPill =>
      fa ? 'مرورگر و دستگاه شما' : 'Your Browser & Device';
  String get chipEncrypted => fa ? 'رمزگذاری شده' : 'Encrypted';
  String get chipDnsProtection => fa ? 'محافظت DNS' : 'DNS Protection';
  String get chipKillSwitch => fa ? 'قطع اضطراری' : 'Kill Switch';
  String get chipNoLogs => fa ? 'بدون ثبت فعالیت' : 'No Activity Logs';
  String get chipGlobalNetwork => fa ? 'شبکه امن جهانی' : 'Global Secure Network';

  String get onboardingGoalHeadline =>
      fa ? 'بیشتر برای چه کاری متصل می‌شوید؟' : 'What will you use Persia Ping for?';
  String get onboardingGoalSub => fa
      ? 'بر اساس نیاز شما، تنظیمات و فیلتر پیشنهادی پس از ورود آماده می‌شود.'
      : 'We save your preferred profile so your locations and routing match your goal.';

  String get onboardingNetworkHeadline =>
      fa ? 'بیشتر روی کدام اینترنت وصل می‌شوید؟' : 'Which network do you use most?';
  String get onboardingNetworkSub => fa
      ? 'اولویت شبکه شما ذخیره می‌شود تا مسیرهای پایدار را سریع‌تر انتخاب کنید.'
      : 'Your network preference is saved to help pick stable routes after sign-in.';

  String get onboardingReadyBadge =>
      fa ? 'تنظیمات اولیه ذخیره شد' : 'Preferences ready';
  String get onboardingReadyHeadline =>
      fa ? 'پروفایل شما برای شروع آماده است' : 'Your profile is ready to go';
  String get onboardingReadySub => fa
      ? 'پس از ورود به حساب، لیست واقعی سرورهای فعال متناسب با اشتراک شما بارگذاری می‌شود.'
      : 'After signing in, your real active server list will load based on your account.';
  String get welcomeGiftBadge =>
      fa ? 'هدیه شروع · بدون پرداخت هیچ هزینه‌ای' : 'Welcome Gift · Completely Free';
  String get welcomeGiftHeadline =>
      fa ? '۳ روز تست رایگان · روزی ۱ گیگابایت' : '3 Days Free · 1 GB/Day';
  String get welcomeGiftSub => fa
      ? 'و بعد از ۳ روز هم روزی ۱۰۰ مگابایت رایگان برای همیشه خواهید داشت.'
      : 'Plus 100 MB/day free forever after your trial ends.';

  String get continueBtn => fa ? 'ادامه' : 'Continue';
  String get getStartedBtn => fa ? 'شروع کنید' : 'Get Started';
  String get skipBtn => fa ? 'رد کردن' : 'Skip';

  // Maintenance & Force Update
  String get maintenanceTitle =>
      fa ? 'سرویس در حال به‌روزرسانی است' : 'Service Under Maintenance';
  String get maintenanceDefaultBody => fa
      ? 'پرشیا پینگ در حال انجام تعمیرات برنامه‌ریزی‌شده است. لطفاً کمی بعد دوباره تلاش کنید.'
      : 'Persia Ping is undergoing scheduled maintenance. Please try again shortly.';
  String get retryBtn => fa ? 'تلاش مجدد' : 'Retry';
  String get updateRequiredTitle =>
      fa ? 'به‌روزرسانی برنامه الزامی است' : 'App Update Required';
  String get updateRequiredBody => fa
      ? 'این نسخه از پرشیا پینگ دیگر پشتیبانی نمی‌شود. لطفاً آخرین نسخه را نصب کنید.'
      : 'This version of Persia Ping is no longer supported. Please install the latest release.';
  String get updateNowBtn => fa ? 'دریافت نسخه جدید' : 'Get Latest Version';

  // Login & Session
  String get loginTitle => fa ? 'ورود به پرشیا پینگ' : 'Sign in to Persia Ping';
  String get loginSubtitle => fa
      ? 'برای فعال‌سازی اشتراک، سهمیه رایگان و همگام‌سازی دستگاه‌ها وارد شوید.'
      : 'Sign in to activate your trial, free allowance, and sync your devices.';
  String get continueWithGoogle =>
      fa ? 'ورود با حساب گوگل' : 'Continue with Google';
  String get orEmailOtp => fa ? 'یا ورود با کد ایمیل' : 'Or sign in with Email OTP';
  String get emailLabel => fa ? 'ایمیل' : 'Email';
  String get emailHint => fa ? 'name@example.com' : 'name@example.com';
  String get sendCode => fa ? 'ارسال کد تأیید' : 'Send verification code';
  String get verifyCode => fa ? 'تأیید و ورود' : 'Verify & Sign In';
  String get otpCodeLabel => fa ? 'کد ۶ رقمی' : '6-digit code';
  String get resendCode => fa ? 'ارسال مجدد کد' : 'Resend code';
  String resendCodeIn(int sec) =>
      fa ? 'ارسال مجدد تا $sec ثانیه دیگر' : 'Resend in ${sec}s';
  String get changeEmailBtn => fa ? 'تغییر ایمیل' : 'Change email';
  String get privacyTermsNote => fa
      ? 'با ورود، سیاست حریم خصوصی پرشیا پینگ را می‌پذیرید.'
      : 'By signing in, you agree to the Persia Ping Privacy Policy.';
  String get viewPrivacyPolicy => fa ? 'مشاهده حریم خصوصی' : 'View Privacy Policy';
  String get apiMissingError => fa
      ? 'آدرس API_BASE_URL هنگام ساخت برنامه تنظیم نشده است.'
      : 'API_BASE_URL was not supplied at build time.';
  String get sessionExpiredMessage => fa
      ? 'نشست شما منقضی شده است. لطفاً دوباره وارد شوید.'
      : 'Your session expired. Please sign in again.';

  // Navigation
  String get navHome => fa ? 'خانه' : 'Home';
  String get navLocations => fa ? 'لوکیشن‌ها' : 'Locations';
  String get navSpeed => fa ? 'تست سرعت' : 'Speed';
  String get navAccount => fa ? 'اشتراک' : 'Account';
  String get navSettings => fa ? 'تنظیمات' : 'Settings';

  // Home
  String get statusUnprotected =>
      fa ? 'شما محافظت نشده‌اید' : 'You are not protected';
  String get statusConnecting =>
      fa ? 'در حال برقراری اتصال...' : 'Connecting...';
  String get statusProtected => fa ? 'اتصال شما ایمن است' : 'You are protected';
  String get pillOff => fa ? 'محافظت غیرفعال' : 'Protection Off';
  String get pillConnecting => fa ? 'در حال همگام‌سازی' : 'Syncing';
  String get pillVerifying => fa ? 'در حال بررسی ترافیک' : 'Verifying traffic';
  String get pillDegraded => fa ? 'بدون عبور ترافیک' : 'No traffic';
  String get pillOn => fa ? 'محافظت فعال' : 'Protected';
  String get quickConnect => fa ? 'اتصال سریع' : 'Quick Connect';
  String get disconnect => fa ? 'قطع اتصال' : 'Disconnect';
  String get cancelConnect => fa ? 'لغو اتصال' : 'Cancel';
  String get dailyAllowance => fa ? 'سهمیه روزانه رایگان' : 'Free Daily Allowance';
  String get unlimitedPlan => fa ? 'اشتراک نامحدود فعال' : 'Unlimited Plan Active';
  String get claimTrial => fa ? 'فعال‌سازی ۳ روز تست رایگان' : 'Activate 3-Day Free Trial';
  String get choosePlanCta => fa ? 'انتخاب اشتراک نامحدود' : 'Choose Plan';
  String get limitReachedTitle =>
      fa ? 'سهمیه رایگان امروز تمام شد' : 'Today’s free data used';
  String get limitReachedSub => fa
      ? 'برای ادامه با حجم نامحدود اشتراک تهیه کنید'
      : 'Choose a plan for unlimited high-speed VPN';
  String get quickServerPicker => fa ? 'انتخاب سریع سرور' : 'Quick Server Picker';
  String get recentConnections => fa ? 'اتصال‌های اخیر' : 'Recent Connections';
  String get encryptedTunnelActive =>
      fa ? 'تونل رمزنگاری‌شده فعال است' : 'Encrypted sing-box tunnel active';
  String get readyForQuickConnect => fa
      ? 'آماده اتصال سریع به بهترین سرور فعال'
      : 'Ready for instant secure VPN connection';
  String get handshakeStep1Title =>
      fa ? 'بررسی تنظیمات امن تونل...' : 'Preparing secure tunnel config...';
  String get handshakeStep2Title =>
      fa ? 'آغاز هسته sing-box...' : 'Starting sing-box VPN core...';
  String get handshakeStep3Title =>
      fa ? 'تأیید مسیر رمزنگاری‌شده...' : 'Verifying encrypted route...';
  String get sessionDurationLabel => fa ? 'مدت اتصال' : 'Session';
  String get protocolLabel => fa ? 'پروتکل' : 'Protocol';
  String get tunnelCoreLabel => fa ? 'هسته' : 'Core';
  String get freeForeverBadge => fa ? 'رایگان همیشگی' : 'Free forever';
  String get exhaustedBadge => fa ? 'به پایان رسید' : 'Exhausted';

  // Locations
  String get locationsTitle => fa ? 'لوکیشن‌ها' : 'Locations';
  String get searchLocations => fa ? 'جستجوی کشور یا شهر...' : 'Search country or city...';
  String get refreshServers => fa ? 'به‌روزرسانی لیست' : 'Refresh servers';
  String get autoOptimal => fa ? 'سریع‌ترین لوکیشن خودکار' : 'Fastest Auto Location';
  String get autoOptimalSub => fa
      ? 'انتخاب هوشمند بهترین سرور از لیست فعال شما'
      : 'Auto-picks the best active server for your account';
  String get autoBadge => fa ? 'خودکار' : 'Auto';
  String get filterAll => fa ? 'همه' : 'All';
  String get filterGaming => fa ? 'گیمینگ' : 'Gaming';
  String get filterSaved => fa ? 'محبوب' : 'Saved';
  String get filterIran => fa ? 'ایران' : 'Iran';
  String get sortByLabel => fa ? 'مرتب‌سازی بر اساس' : 'Sort by';
  String get sortPopular => fa ? 'محبوب‌ترین' : 'Popularity';
  String get sortPing => fa ? 'کمترین پینگ' : 'Lowest Ping';
  String get sortAlpha => fa ? 'الفبا (A–Z)' : 'A–Z';
  String get resetFilters => fa ? 'بازنشانی' : 'Reset';
  String get countriesRegionsHeader =>
      fa ? 'فهرست کشورها و سرورها' : 'Countries & Regions';
  String get gamingSectionHeader =>
      fa ? 'سرورهای بهینه گیمینگ' : 'Gaming Optimized Locations';
  String get savedSectionHeader =>
      fa ? 'لوکیشن‌های منتخب شما' : 'Your Saved Locations';
  String get iranSectionHeader =>
      fa ? 'مسیر ویژه ایرانیان خارج از کشور' : 'Iran Gateway Routes';
  String get iranAbroadSubtitle =>
      fa ? 'ویژه ایرانیان خارج از کشور' : 'For Iranians abroad';
  String get gamingOptimizedTag =>
      fa ? 'بهینه برای گیمینگ' : 'Gaming optimized';
  String get gamingLockedTitle =>
      fa ? 'سرورهای گیمینگ ویژه اشتراک نامحدود است' : 'Gaming servers require a Paid Plan';
  String get gamingLockedBody => fa
      ? 'کاربران تست رایگان و سهمیه روزانه به سرورهای استاندارد و ایران دسترسی دارند. برای سرورهای گیمینگ (گروه ۷) پلن خود را ارتقا دهید.'
      : 'Free trial and daily allowance include standard & Iran routes. Upgrade to unlock Gaming (Group 7) low-ping servers.';
  String get unlockGamingCta =>
      fa ? 'ارتقا و باز کردن گیمینگ' : 'Upgrade to Unlock Gaming';
  String get noSavedServersTitle =>
      fa ? 'هنوز سروری به محبوب‌ها اضافه نکرده‌اید' : 'No saved servers yet';
  String get noSavedServersBody => fa
      ? 'با لمس ستاره کنار هر سرور، سریع‌ترین دسترسی را همیشه اینجا داشته باشید.'
      : 'Tap the star next to any server to pin it here for quick access.';
  String get showAllLocations =>
      fa ? 'نمایش همه لوکیشن‌ها' : 'Show All Locations';
  String get noSearchMatches =>
      fa ? 'هیچ سروری با این جستجو پیدا نشد.' : 'No servers match your search.';

  // Speed test
  String get speedTestTitle => fa ? 'تست سرعت و پینگ' : 'Speed & Ping Test';
  String get speedTestSubtitle => fa
      ? 'اندازه‌گیری واقعی پینگ و سرعت دانلود مستقیم از سرور'
      : 'Real latency and throughput measured directly from the server';
  String get runSpeedTest => fa ? 'شروع تست سرعت' : 'Run Speed Test';
  String get testingSpeed => fa ? 'در حال اندازه‌گیری...' : 'Measuring...';
  String get latencyLabel => fa ? 'پینگ' : 'Latency';
  String get downloadLabel => fa ? 'دانلود' : 'Download';
  String get jitterLabel => fa ? 'جیتر' : 'Jitter';
  String get measuredThroughput =>
      fa ? 'سرعت واقعی دانلود اندازه‌گیری‌شده' : 'Measured download throughput';
  String get speedTestFailed => fa
      ? 'اندازه‌گیری سرعت دانلود ناموفق بود. اتصال خود را بررسی کنید.'
      : 'Could not measure download throughput. Check your connection.';
  String get speedTestSignInRequired => fa
      ? 'برای اندازه‌گیری سرعت دانلود وارد حساب خود شوید.'
      : 'Sign in to measure download throughput.';

  // Account & Plans
  String get accountTitle => fa ? 'حساب و اشتراک' : 'Account & Plans';
  String get activeSubscription => fa ? 'وضعیت فعلی اشتراک' : 'Current Membership';
  String get availablePlans => fa ? 'اشتراک نامحدود' : 'Unlimited Plans';
  String get plansSubline => fa
      ? 'تمام لوکیشن‌ها · سرورهای گیمینگ · بدون محدودیت روزانه'
      : 'All locations · Gaming servers · Unlimited daily data';
  String get oneUserLabel => fa ? '۱ کاربره' : '1 User';
  String get twoUsersLabel => fa ? '۲ کاربره' : '2 Users';
  String get buyPlan => fa ? 'فعال‌سازی پلن' : 'Activate Plan';
  String get promoCodeLabel => fa ? 'کد تخفیف (اختیاری)' : 'Promo code (optional)';
  String get comparePlansBtn =>
      fa ? 'مقایسه رایگان و نامحدود' : 'Compare Free vs. Unlimited';
  String get instantActivation => fa ? 'فعال‌سازی آنی' : 'Instant activation';
  String get telegramSupport => fa ? 'پشتیبانی تلگرام' : 'Telegram Support';
  String get telegramSupportSub => fa
      ? 'پاسخ‌گویی مستقیم برای مشکل اتصال یا اشتراک'
      : 'Direct help for connection or plan issues';
  String get bestValueBadge => fa ? 'به‌صرفه‌ترین انتخاب' : 'Best Value';
  String get signOut => fa ? 'خروج از حساب کاربری' : 'Sign Out';
  String get tomanCurrency => fa ? 'تومان' : 'Toman';
  String get paymentConfirmed => fa
      ? 'پرداخت تأیید شد و اشتراک شما فعال است.'
      : 'Payment confirmed and your subscription is active.';
  String get paymentPending => fa
      ? 'پرداخت هنوز در انتظار تأیید درگاه است.'
      : 'Payment is still awaiting gateway confirmation.';
  String get noPlansAvailable => fa
      ? 'در حال حاضر پلن فعالی دریافت نشده است. لطفاً به‌روزرسانی کنید.'
      : 'No active subscription plans loaded yet. Tap refresh to retry.';

  // Settings
  String get settingsTitle => fa ? 'تنظیمات' : 'Settings';
  String get languageSetting => fa ? 'زبان' : 'Language';
  String get themeSetting => fa ? 'پوسته' : 'Theme';
  String get darkTheme => fa ? 'تیره' : 'Dark';
  String get lightTheme => fa ? 'روشن' : 'Light';
  String get connectionSecuritySection =>
      fa ? 'اتصال و امنیت' : 'Connection & Security';
  String get notificationsSupportSection =>
      fa ? 'اعلان‌ها و پشتیبانی' : 'Notifications & Support';
  String get autoReconnect => fa ? 'اتصال مجدد خودکار' : 'Auto-Reconnect';
  String get autoReconnectSub => fa
      ? 'اتصال سریع به آخرین مسیر امن هنگام تغییر شبکه'
      : 'Automatically restores secure tunnel on network switch';
  String get killSwitch => fa ? 'قطع اضطراری (Kill Switch)' : 'Kill Switch';
  String get killSwitchSub => fa
      ? 'جلوگیری از نشت ترافیک هنگام قطع ناگهانی VPN'
      : 'Blocks unencrypted traffic if VPN drops';
  String get killSwitchGuideTitle =>
      fa ? 'راهنمای Kill Switch اندروید' : 'Android Kill Switch Guide';
  String get killSwitchGuideBody => fa
      ? 'برای مسدودسازی کامل ترافیک بدون VPN در سطح سیستم‌عامل اندروید، مراحل زیر را انجام دهید:'
      : 'To block all non-VPN traffic at the Android OS level, follow these 3 steps:';
  String get killSwitchStep1 => fa
      ? '۱. به Settings > Network & Internet > VPN در گوشی خود بروید.'
      : '1. Open Settings > Network & Internet > VPN on your device.';
  String get killSwitchStep2 => fa
      ? '۲. روی آیکون چرخ‌دنده کنار Persia Ping بزنید.'
      : '2. Tap the gear icon next to Persia Ping.';
  String get killSwitchStep3 => fa
      ? '۳. گزینه‌های Always-on VPN و Block connections without VPN را فعال کنید.'
      : '3. Enable Always-on VPN and Block connections without VPN.';
  String get pauseNotifications => fa ? 'توقف اعلان‌ها' : 'Pause notifications';
  String get pauseNotificationsSub => fa
      ? 'مخفی‌سازی هشدارهای مصرف و تغییر وضعیت'
      : 'Mute status & daily allowance alerts';
  String get privacyPolicyTitle => fa ? 'سیاست حریم خصوصی' : 'Privacy Policy';
  String get privacyPolicySub => fa
      ? 'شفافیت درباره رمزنگاری و داده‌های نگهداری‌شده'
      : 'Transparency on encryption and account data handling';
  String get securityInfo => fa ? 'امنیت ارتباط و گواهی' : 'Transport Security';
  String get pinningActive => fa ? 'پینینگ SPKI فعال (Release)' : 'SPKI Pinning Active (Release)';
  String get pinningOff => fa ? 'پینینگ خاموش (Debug)' : 'Pinning Off (Debug)';
  String get appVersionLabel => fa ? 'نسخه برنامه' : 'App Version';
  String get vpnCoreLabel => fa ? 'هسته تونل VPN' : 'VPN Tunnel Core';
  String get noServersAvailable => fa
      ? 'هیچ سروری بارگذاری نشده است. برای دریافت سرورهای فعال روی به‌روزرسانی بزنید.'
      : 'No servers loaded yet. Tap refresh to fetch active servers.';

  // Trial Splash & Paywall Sheet
  String get trialSplashTitle =>
      fa ? 'سهمیه رایگان پرشیا پینگ' : 'Persia Ping Free Allowance';
  String get trialPhase1Title =>
      fa ? '۳ روز اول: روزی ۱ گیگابایت رایگان' : 'First 3 Days: 1 GB/day Free';
  String get trialPhase1Sub => fa
      ? 'سرعت کامل روی سرورهای استاندارد و درگاه ایران بدون پرداخت هزینه'
      : 'Full speed on standard & Iran gateway routes at zero cost';
  String get trialPhase2Title =>
      fa ? 'پس از تست: روزی ۱۰۰ مگابایت رایگان همیشگی' : 'After Trial: 100 MB/day Free Forever';
  String get trialPhase2Sub => fa
      ? 'سهمیه روزانه شما هر ۲۴ ساعت تمدید می‌شود تا همیشه متصل بمانید'
      : 'Your daily free allowance resets every 24 hours so you stay reachable';
  String get paywallHeadline =>
      fa ? 'ارتقا به اشتراک نامحدود' : 'Upgrade to Unlimited';
  String get paywallSub => fa
      ? 'حجم کاملاً نامحدود، سرورهای گیمینگ پینگ پایین و پشتیبانی همزمان تا ۲ دستگاه'
      : 'Unlimited daily traffic, low-ping Gaming servers, and up to 2 devices';

  // Account Deletion (two-step destructive confirmation)
  String get cancelBtn => fa ? 'انصراف' : 'Cancel';
  String get closeBtn => fa ? 'بستن' : 'Close';
  String get deleteAccount => fa ? 'حذف دائمی حساب کاربری' : 'Delete Account';
  String get deleteAccountStep1Title =>
      fa ? 'حذف حساب کاربری؟' : 'Delete your account?';
  String get deleteAccountStep1Body => fa
      ? 'با حذف حساب، تمامی دستگاه‌ها قطع شده و اشتراک فعال و اطلاعات حساب شما به صورت دائمی پاک می‌شوند. این عملیات قابل بازگشت نیست.'
      : 'Deleting your account permanently removes your profile, revokes all devices, and terminates any active subscription. This cannot be undone.';
  String get deleteAccountStep1Confirm => fa ? 'ادامه برای تأیید نهایی' : 'Continue';
  String get deleteAccountStep2Title =>
      fa ? 'تأیید نهایی حذف حساب' : 'Final confirmation';
  String get deleteAccountStep2Body => fa
      ? 'آیا کاملاً مطمئن هستید که می‌خواهید حساب پرشیا پینگ خود را برای همیشه حذف کنید؟'
      : 'Are you completely sure you want to permanently delete your Persia Ping account?';
  String get deleteAccountStep2Confirm =>
      fa ? 'بله، حساب را دائمی حذف کن' : 'Yes, delete permanently';
  String get accountDeletedMessage => fa
      ? 'حساب کاربری شما با موفقیت حذف شد.'
      : 'Your account has been permanently deleted.';

  // Second-Device Limit, Cooldown & Paywall
  String get deviceLimitReachedMessage => fa
      ? 'ظرفیت دستگاه‌های فعال این اشتراک پر شده است. برای اتصال در این دستگاه، پلن خود را ارتقا دهید یا یک دستگاه قدیمی را حذف کنید.'
      : 'All device slots on your plan are in use. Upgrade your plan or remove an existing device to connect here.';
  String slotCooldownMessage(int? retryAfterSeconds) {
    if (retryAfterSeconds != null && retryAfterSeconds > 0) {
      final hours = (retryAfterSeconds / 3600).ceil();
      if (hours >= 1) {
        return fa
            ? 'این اسلات دستگاه به تازگی آزاد شده و پس از حدود $hours ساعت دوباره قابل اتصال است. برای اتصال فوری می‌توانید پلن با ظرفیت بیشتر تهیه کنید.'
            : 'This device slot was recently freed and can be re-bound in about $hours hour(s). Upgrade your plan to connect immediately.';
      }
      final mins = (retryAfterSeconds / 60).ceil();
      return fa
          ? 'این اسلات دستگاه پس از حدود $mins دقیقه دوباره قابل اتصال است.'
          : 'This device slot can be re-bound in about $mins minute(s).';
    }
    return fa
        ? 'پس از حذف هر دستگاه، اسلات آزادشده به مدت ۲۴ ساعت در دوره انتظار قرار می‌گیرد.'
        : 'After removing a device, the freed slot has a 24-hour re-bind cooldown.';
  }

  String get upgradeOrManageTitle =>
      fa ? 'نیاز به اسلات دستگاه جدید' : 'Device Slot Required';
  String get upgradeOrManageSubtitle => fa
      ? 'برای استفاده همزمان روی چند دستگاه، پلن مناسب انتخاب کنید یا دستگاه‌های قبلی را مدیریت کنید.'
      : 'Choose a multi-device plan or manage your connected devices to free a slot.';
  String get manageDevicesBtn => fa ? 'مدیریت دستگاه‌ها' : 'Manage Devices';
  String get deviceSlotsFullHint => fa
      ? 'برای ورود در این دستگاه، ابتدا در «مدیریت دستگاه‌ها» یک دستگاه قدیمی را حذف کنید.'
      : 'Remove an older device in Manage Devices, then sign in here.';
  String get openManageDevices => fa ? 'باز کردن مدیریت دستگاه‌ها' : 'Open device manager';
  String get viewPlansBtn => fa ? 'مشاهده پلن‌ها' : 'View Plans';

  // Devices Screen
  String get devicesTitle => fa ? 'دستگاه‌های متصل' : 'Connected Devices';
  String get devicesSubtitle => fa
      ? 'دستگاه‌های واردشده به حساب شما'
      : 'Devices signed in to your account';
  String get currentDeviceBadge => fa ? 'دستگاه فعلی' : 'Current Device';
  String get currentDeviceNonRemovable => fa
      ? 'دستگاه فعلی قابل حذف نیست'
      : 'Current device cannot be removed';
  String get removeDeviceBtn => fa ? 'حذف دستگاه' : 'Remove';
  String get removeDeviceDialogTitle =>
      fa ? 'حذف این دستگاه؟' : 'Remove this device?';
  String get removeDeviceDialogBody => fa
      ? 'نشست این دستگاه فوراً لغو می‌شود و اسلات آن به مدت ۲۴ ساعت پیش از اتصال دستگاه جدید در حالت انتظار قرار می‌گیرد.'
      : 'This device will be signed out immediately and its slot will enter a 24-hour cooldown before a new device can bind to it.';
  String get deviceRemovedMessage => fa
      ? 'دستگاه با موفقیت حذف شد. اسلات آن پس از ۲۴ ساعت مجدداً آزاد می‌شود.'
      : 'Device removed. Its slot will be available to re-bind after 24 hours.';
  String get noDevicesFound =>
      fa ? 'هیچ دستگاه فعالی ثبت نشده است.' : 'No active devices found.';
  String slotLabel(int slot) => fa ? 'اسلات $slot' : 'Slot $slot';
  String get unassignedSlot => fa ? 'بدون اسلات متصل' : 'No bound slot';
  String get cooldownNoticeTitle =>
      fa ? 'قانون ۲۴ ساعته تغییر دستگاه' : '24-Hour Re-bind Cooldown';
  String get cooldownNoticeBody => fa
      ? 'پس از حذف یک دستگاه، اسلات آزادشده برای جلوگیری از سوءاستفاده به مدت ۲۴ ساعت قفل می‌ماند و سپس برای دستگاه جدید در دسترس قرار می‌گیرد.'
      : 'When you remove a device, its freed slot enters a 24-hour cooldown before another device can claim it.';

  // About & Open-Source Licenses
  String get aboutLicensesTitle =>
      fa ? 'درباره برنامه و مجوزها' : 'About & Licenses';
  String get aboutLicensesSubtitle => fa
      ? 'اطلاعات نسخه، هسته sing-box، کد منبع و مجوزهای متن‌باز'
      : 'App version, sing-box credit, source code & open-source notices';
  String get appLicenseLabel =>
      fa ? 'مجوز کلاینت اندروید' : 'Android Client License';
  String get appLicenseValue => 'GNU GPL v3.0';
  String get trademarkNotice => fa
      ? 'نام و لوگوی Persia Ping علائم تجاری محفوظ هستند و تحت مجوز GPL-3.0 برای استفاده مجدد واگذار نمی‌شوند.'
      : 'The Persia Ping name and logo are reserved trademarks and are not licensed for reuse under GPL-3.0.';
  String get singboxCreditTitle => 'sing-box (SagerNet)';
  String get singboxCreditSubtitle => fa
      ? 'هسته تونل VPN تحت مجوز GPL-3.0-or-later — مشاهده مخزن رسمی'
      : 'VPN tunnel core licensed under GPL-3.0-or-later — View upstream repository';
  String get sourceCodeTitle => fa ? 'کد منبع کلاینت' : 'Client Source Code';
  String get sourceCodeSubtitle => fa
      ? 'مشاهده کد منبع کلاینت اندروید پرشیا پینگ (GPL-3.0)'
      : 'View the Persia Ping Android client source code (GPL-3.0)';
  String get openSourceComponentsTitle =>
      fa ? 'اجزا و کتابخانه‌های متن‌باز' : 'Open-Source Components';
  String get viewAllPackageLicensesBtn =>
      fa ? 'مشاهده تمام مجوزهای بسته‌ها' : 'View All Package Licenses';

  // Speed Gauge Stage Labels
  String get speedStageReady =>
      fa ? 'آماده اندازه‌گیری واقعی' : 'Ready for real measurement';
  String get speedStageLatency =>
      fa ? 'در حال سنجش پینگ و جیتر...' : 'Measuring latency & jitter...';
  String get speedStageDownload =>
      fa ? 'در حال دانلود بسته ۲ مگابایتی...' : 'Measuring 2 MB download...';
  String get speedStageComplete =>
      fa ? 'سرعت واقعی اندازه‌گیری شد' : 'Real throughput measured';
  String get speedStageError =>
      fa ? 'تست سرعت ناموفق بود' : 'Measurement failed';
  String get speedRetestBtn => fa ? 'تست مجدد سرعت' : 'Run Again';
}

