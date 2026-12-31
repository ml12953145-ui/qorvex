    final sections = <Item>[
      (Icons.phone_android, 'الشاشة الرئيسية', () => push(const HomeSettingsPage())),
      (Icons.apps, 'قائمة التطبيقات', () => tab(0)),
      (Icons.search, 'البحث', null),
      (Icons.dock, 'الشريط السفلي', null),
      (Icons.folder, 'المجلدات', null),
      (Icons.palette, 'الشكل والمظهر', null),
      (Icons.format_paint, 'السمات', () => push(Themes(store: store))),
      (Icons.auto_awesome, 'الإبداع', null),
      (Icons.dashboard, 'الخلاصة', () => push(Scaffold(
          appBar: AppBar(title: const Text('الخلاصة')), body: const InfoPage()))),
      (Icons.notifications, 'شارات الإشعارات', null),
      (Icons.gesture, 'الإيماءات', null),
      (Icons.cloud_upload, 'النسخ والاسترجاع', () => page('النسخ والاسترجاع', [
            (Icons.restart_alt, 'إعادة تعيين الإعدادات', reset),
          ])),
      (Icons.home, 'المشغل الافتراضي', () => native.invokeMethod('homeSettings')),
      (Icons.info, 'عن البرنامج',
          () => showAboutDialog(context: context, applicationName: 'QORVEX')),
    ];
