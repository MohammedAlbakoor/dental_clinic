# برومبتات إصلاح مشروع إدارة عيادة الأسنان

استخدم هذه البرومبتات بالترتيب. أرسل برومبتًا واحدًا فقط في كل مرة، وبعد اكتماله وتشغيل الاختبارات انتقل للذي يليه. الهدف هو إصلاح المشاكل بشكل شامل دون خلط مراحل الأمان، قاعدة البيانات، الباك اند، الواجهة، والأداء.

## قواعد عامة لكل برومبت

- اقرأ الملفات المرتبطة قبل التعديل.
- لا تحذف تغييرات المستخدم.
- لا تضف بيانات وهمية أو APIs وهمية.
- لا تغير نطاق المشكلة إلا إذا كان ضروريًا لإكمال الإصلاح.
- بعد كل إصلاح شغل الاختبارات المناسبة:
  - `php artisan test` داخل `backend` عند تعديل Laravel.
  - `flutter analyze` عند تعديل Flutter.
  - اختبارات feature/unit مخصصة عند إضافة سلوك جديد.
- في نهاية كل برومبت اكتب ملخصًا واضحًا: الملفات المعدلة، السلوك الذي تغير، الاختبارات التي نجحت، وأي مخاطر متبقية.

---

## البرومبت 1: تنظيف أسرار وملفات الإنتاج الحساسة

أصلح مشاكل الأسرار والملفات الحساسة في المشروع.

المطلوب:
- راجع `backend/.env`, `backend/.env.production`, `backend/env - Copy.env`, `backend/.env.example`.
- لا تترك APP_KEY أو كلمات مرور أو MinIO/AWS secrets حقيقية أو شبه حقيقية داخل ملفات قابلة للمشاركة.
- أبقِ `.env.example` كقالب آمن فقط.
- تأكد أن `.gitignore` يمنع ملفات البيئة وملفات storage الخاصة من الدخول مستقبلًا.
- راجع `backend/storage/app/private` واقترح طريقة تنظيف آمنة دون حذف بيانات المستخدم تلقائيًا إلا إذا طلبت ذلك صراحة.

التحقق:
- اعرض نتيجة البحث عن `APP_KEY|PASSWORD|SECRET|TOKEN|AWS_ACCESS_KEY|AWS_SECRET` في ملفات البيئة بعد الإصلاح.
- لا تشغل migration أو tests إذا كان الإصلاح مقتصرًا على ملفات البيئة، إلا إذا تغير كود Laravel.

---

## البرومبت 2: تقوية CORS وبيئة الإنتاج

أصلح إعدادات CORS والبيئة بحيث لا تكون مفتوحة افتراضيًا للإنتاج.

المطلوب:
- راجع `backend/config/cors.php` وملفات البيئة.
- اجعل `CORS_ALLOWED_ORIGINS` مطلوبًا أو آمنًا في الإنتاج بدل `*`.
- أضف توثيقًا قصيرًا في README أو ملف إعداد موجود يوضح قيم الإنتاج المطلوبة.
- تأكد أن التطوير المحلي لا ينكسر.

التحقق:
- شغل `php artisan test`.
- اشرح القيم المطلوبة للإنتاج بدون وضع أسرار.

---

## البرومبت 3: تطبيق صلاحيات الفرع والطبيب على مستوى البيانات

أصلح الخطر الأكبر في الصلاحيات: المستخدم الذي يملك صلاحية عامة لا يجب أن يرى كل فروع/أطباء العيادة إذا كان مقيدًا.

المطلوب:
- راجع جداول `user_branch` و `user_doctor_access`.
- أنشئ أو استخدم scopes/service مشترك لتصفية queries حسب:
  - المستخدم admin/manager يرى حسب صلاحياته.
  - موظف الاستقبال يرى فروعه فقط.
  - الطبيب يرى بياناته أو البيانات المسموحة له فقط.
- طبق ذلك على المرضى، المواعيد، الزيارات، الفواتير، المدفوعات، التقارير، المخزون، والمرفقات.
- لا تعتمد على إخفاء الواجهة فقط؛ يجب أن يكون enforcement في backend.

التحقق:
- أضف feature tests تثبت أن مستخدم فرع لا يرى بيانات فرع آخر.
- أضف tests للطبيب حتى لا يرى زيارات/مواعيد طبيب آخر بدون صلاحية.
- شغل `php artisan test`.

---

## البرومبت 4: حماية مسارات المزامنة Sync

أصلح صلاحيات `/api/sync/*`.

المطلوب:
- راجع `backend/routes/sync.php`, `SyncController`, `SyncService`, و permission keys.
- أضف middleware مناسب مثل `sync.manage` أو صلاحيات دقيقة حسب العملية.
- تأكد أن push/pull/resolve-conflict لا يسمح لأي مستخدم authenticated فقط بالوصول.
- حافظ على صلاحيات العمليات الداخلية داخل `SyncService` ولا تكسرها.

التحقق:
- أضف tests لمستخدم بدون `sync.manage`.
- شغل `php artisan test`.

---

## البرومبت 5: إصلاح فلتر مرضى عليهم مديونية وملخص المريض

أصلح السلوك fake في المرضى.

المطلوب:
- راجع `backend/app/Http/Controllers/Api/PatientController.php`.
- أصلح فلتر `has_debt` ليعتمد على فواتير غير مدفوعة أو `remaining_amount > 0`.
- أصلح `summary` ليعيد:
  - الرصيد الحقيقي.
  - إجمالي المدفوع.
  - عدد الفواتير المفتوحة.
  - آخر زيارة.
  - الموعد القادم.
- تأكد أن الصلاحيات المالية تخفي الحقول المالية عند عدم وجود permission مناسب.

التحقق:
- أضف/حدث tests في `PatientsModuleTest`.
- شغل `php artisan test`.
- تأكد من عدم كسر Flutter models إذا تغير شكل response.

---

## البرومبت 6: إصلاح تقارير المخزون والتحليلات

أصلح report bug في المخزون.

المطلوب:
- راجع `backend/app/Services/Reports/ReportingEngine.php`.
- أصلح استخدام `inventory_category_id` لأنه غير موجود، واستخدم `category_id` أو relation صحيحة.
- راجع endpoints:
  - `/api/reports/inventory`
  - `/api/reports/inventory-analytics`
  - exports المرتبطة.
- تأكد أن التقرير يعمل مع أصناف بدون category.

التحقق:
- أضف test يستدعي inventory analytics ببيانات فيها category.
- شغل `php artisan test`.

---

## البرومبت 7: إضافة pagination وحدود آمنة للقوائم الكبيرة

أصلح مخاطر الأداء الناتجة عن تحميل كل البيانات دفعة واحدة.

المطلوب:
- راجع controllers التي تستخدم `get()` في index endpoints:
  - appointments, visits, invoices, payments, expenses, treatment plans, inventory items, purchases, suppliers, assets, doctors, employees, attendance, payroll, reports schedules.
- أضف pagination موحدًا حيث يلزم.
- حافظ على توافق Flutter: إن كانت الواجهة تتوقع List فقط، حدث datasource/model parsing لاستقبال envelope مع meta أو وفر backward compatibility.
- لا تطبق pagination على القوائم الصغيرة الثابتة مثل permissions/categories إلا إذا كان منطقيًا.

التحقق:
- أضف tests للـ pagination والـ meta.
- شغل `php artisan test`.
- شغل `flutter analyze`.

---

## البرومبت 8: استبدال Global Search ببحث Backend حقيقي

أصلح global search حتى لا يحمل كل الوحدات في الواجهة.

المطلوب:
- راجع `lib/features/search` ومصادر البيانات الحالية.
- أضف endpoint backend مثل `/api/search` أو `/api/global-search`.
- يجب أن يبحث في المرضى، المواعيد، الزيارات، الفواتير، والخطط العلاجية مع احترام الصلاحيات والفرع/الطبيب.
- أضف limit و pagination بسيط أو sections محدودة.
- حدث Flutter لاستخدام endpoint الجديد.

التحقق:
- أضف feature tests للبحث والصلاحيات.
- شغل `php artisan test`.
- شغل `flutter analyze`.

---

## البرومبت 9: إكمال ملخص مالية الموعد

أكمل القسم غير المتصل في تفاصيل الموعد.

المطلوب:
- راجع `appointment_detail_panel.dart`, appointment models/resources, invoices/payments/visits relation.
- أضف backend data أو endpoint يعيد financial summary للموعد:
  - invoice total.
  - paid amount.
  - remaining amount.
  - linked visit/invoices.
- حدث Flutter لإظهار البيانات بدل رسالة `appointmentFinanceUnavailable`.
- إذا لم يكن لدى المستخدم صلاحية مالية، أخفِ القسم أو اعرض حالة صلاحيات مناسبة.

التحقق:
- Backend feature tests.
- Flutter analyze.

---

## البرومبت 10: ربط استهلاك المخزون بالعلاجات والزيارات

أضف workflow حقيقي لاستهلاك مواد المخزون من العلاج.

المطلوب:
- صمم جدولًا واضحًا مثل `treatment_stock_usages` أو `visit_inventory_usages`.
- اربط السجل بـ patient, visit, treatment_plan_item, inventory_item, doctor, branch.
- عند تسجيل استخدام مادة، أنشئ inventory movement من نوع usage واخصم الكمية.
- امنع الكمية السالبة إلا إذا كان النظام يسمح بذلك بإعداد واضح.
- أضف واجهة Flutter داخل الزيارة أو العلاج لإضافة/عرض المواد المستخدمة.

التحقق:
- Migrations + models + service + controller + routes + requests + resources.
- Feature tests للخصم، rollback عند الخطأ، والصلاحيات.
- `php artisan test`.
- `flutter analyze`.

---

## البرومبت 11: إكمال تكرار المواعيد والتنبيهات

أكمل الحقول الموجودة غير المستخدمة في المواعيد.

المطلوب:
- راجع `repeat_rule`, `reminder_at`, notifications jobs/services.
- نفذ توليد المواعيد المتكررة أو وثق/أزل الحقل من الواجهة إذا لن يستخدم الآن.
- نفذ reminder job يرسل notification قبل الموعد حسب الإعداد.
- امنع التكرار من إنشاء تعارضات.

التحقق:
- Tests لتكرار المواعيد.
- Tests للتذكير.
- `php artisan test`.

---

## البرومبت 12: تقوية رفع وتنزيل المرفقات

أصلح مخاطر upload.

المطلوب:
- راجع clinical attachments و invoice attachments.
- أضف MIME allowlist واضحة للصور، PDF، ومستندات العيادة المسموحة.
- تحقق من الامتداد والحجم واسم الملف.
- تأكد أن تنزيل المرفقات يطبق صلاحيات وrow-level scope.
- لا تجعل الملفات private متاحة public web.

التحقق:
- Tests لرفض ملفات غير مسموحة.
- Tests أن مستخدم غير مخول لا ينزل مرفق مريض آخر.
- `php artisan test`.

---

## البرومبت 13: تحسين exports والتقارير الثقيلة

أصلح دقة وأداء التصدير.

المطلوب:
- راجع `ReportExportService`, `ReportingEngine`, `FinancialLedgerReportService`.
- لا تقطع PDF عند 42 row دون تحذير. إما صدّر كل البيانات بتنسيق صفحات صحيح أو وضح أن PDF summary فقط ووفّر XLSX كامل.
- اجعل download streaming بدل قراءة الملف كاملًا في الذاكرة.
- ضع حدًا أقصى لنطاق التاريخ أو اجعل التصدير async حقيقيًا.
- تأكد أن `QUEUE_CONNECTION=sync` لا يسبب تجميد في الإنتاج؛ وثق queue worker.

التحقق:
- Tests لتصدير تقرير كبير نسبيًا.
- `php artisan test`.

---

## البرومبت 14: إصلاح واجهة اللغة العربية و RTL والنصوص القديمة

نظف مشاكل تجربة المستخدم واللغة.

المطلوب:
- أصلح mojibake في `lib/shared/widgets/app_topbar.dart`.
- راجع localization strings القديمة مثل `consentFormsUnavailableMessage`.
- قلل النصوص الإنجليزية hardcoded في الواجهة حيث توجد localization.
- تأكد أن labels والرسائل المهمة متوفرة بالعربية والإنجليزية.
- لا تغير تصميم كبير؛ فقط إصلاحات اتساق ولغة.

التحقق:
- `flutter analyze`.
- تشغيل سريع للواجهة إن أمكن والتأكد من عدم كسر l10n generation.

---

## البرومبت 15: استبدال عرض IDs بأسماء مفهومة

حسن الواجهة التي تعرض `doctor_id`, `branch_id`, `chair_id` بدل أسماء.

المطلوب:
- راجع تفاصيل الموعد، بوابة المريض، فلاتر المرضى، lab cases، وأي شاشة تعرض IDs.
- حدث resources/backend أو Flutter models لجلب أسماء الطبيب/الفرع/الكرسي عند الحاجة.
- حافظ على IDs داخليًا، لكن لا تعرضها للمستخدم النهائي إلا في وضع debug.

التحقق:
- `php artisan test` إذا تغيرت resources.
- `flutter analyze`.

---

## البرومبت 16: إكمال reset/change password

أكمل تجربة تغيير واستعادة كلمة المرور.

المطلوب:
- راجع `AuthController`, `auth.php`, Flutter auth pages.
- أضف change password للمستخدم المسجل دخوله.
- إن كان reset link backend موجودًا، أضف شاشة Flutter أو وثق الاعتماد على رابط web خارجي.
- أضف validation قوي لكلمة المرور وتأكيدها.

التحقق:
- Feature tests لكلمة المرور الحالية/الجديدة.
- `php artisan test`.
- `flutter analyze`.

---

## البرومبت 17: اختبار بصري وتشغيلي شامل للواجهة

نفذ QA runtime بعد الإصلاحات الأساسية.

المطلوب:
- شغل backend و Flutter.
- افتح الشاشات الرئيسية:
  - dashboard, patients, appointments, visits, dental chart, treatment plans, invoices, payments, inventory, purchases, suppliers, reports, settings, users/roles.
- تحقق من:
  - navigation.
  - buttons.
  - empty/loading/error states.
  - Arabic RTL.
  - responsive desktop/tablet/mobile إن أمكن.
- سجل أي مشاكل كقائمة إصلاحات صغيرة.

التحقق:
- screenshots أو وصف واضح لما تم فحصه.
- `flutter analyze`.
- `php artisan test`.

---

## البرومبت 18: مراجعة نهائية للإنتاج

نفذ فحص readiness أخير بعد كل الإصلاحات.

المطلوب:
- راجع الأمان، الصلاحيات، قاعدة البيانات، الأداء، الواجهة، والتوثيق.
- شغل:
  - `php artisan test`
  - `flutter analyze`
  - أي tests إضافية أُضيفت أثناء الإصلاح.
- اكتب تقريرًا عربيًا نهائيًا يحدد:
  - ما تم إصلاحه.
  - ما بقي.
  - هل المشروع جاهز للإنتاج أم لا.
  - خطوات النشر الآمن.

التحقق:
- لا تعدل ميزات جديدة في هذا البرومبت إلا لإصلاح عطل مباشر يمنع الاختبارات.
---

## البرومبت 19: إصلاح انهيار التنقل بعد تسجيل الدخول والصلاحيات الفارغة

أصلح مشكلة `RangeError` في واجهة Flutter عند بناء `NavigationView` إذا كانت قائمة عناصر التنقل فارغة أو إذا كانت صلاحيات المستخدم لا تسمح بأي صفحة.

المطلوب:
- راجع `lib/shared/widgets/app_sidebar.dart`.
- تأكد أن `NavigationPane.selected` لا يأخذ `0` عندما تكون القائمة فارغة.
- أضف حماية في `onChanged` من أي index خارج النطاق.
- راجع سبب وصول المستخدم إلى AppShell بدون وجهات مرئية:
  - session قديم في التخزين الآمن.
  - مستخدم بلا role.
  - role بلا permissions.
  - API `/auth/me` لا يعيد permissions.
- أضف حالة واجهة واضحة عندما يكون المستخدم مسجلًا لكن بلا صلاحيات، مع زر خروج.
- لا تجعل التطبيق ينهار بسبب خطأ صلاحيات أو جلسة قديمة.

التحقق:
- شغل `flutter test`.
- اختبر يدويًا مستخدم Admin كامل الصلاحيات.
- اختبر يدويًا مستخدم بلا صلاحيات وتأكد أن الشاشة تعرض رسالة واضحة بدل crash.

---

## البرومبت 20: تثبيت بيانات الدخول وتهيئة Seeders للتطوير

أصلح تجربة الدخول في بيئة التطوير بحيث تكون بيانات الدخول واضحة وقابلة للتكرار.

المطلوب:
- راجع `backend/database/seeders/DatabaseSeeder.php`.
- تأكد أن seeder ينشئ Admin role ويربطه بكل الصلاحيات.
- تأكد أن seeder ينشئ مستخدم admin افتراضيًا:
  - email: `admin@example.com`
  - password: `password` أو قيمة `ADMIN_PASSWORD` من `.env`.
- تأكد أن كلمة المرور تمر عبر cast `hashed` ولا تحفظ كنص صريح.
- أضف أمر أو توثيق واضح لتشغيل:
  - `php artisan migrate`
  - `php artisan db:seed`
- لا تستخدم `migrate:fresh` إلا إذا طلب المستخدم صراحة لأن ذلك يحذف البيانات.
- أضف اختبار أو assertion بسيط أن المستخدم admin لديه صلاحيات بعد seeding إن كان مناسبًا.

التحقق:
- استعلم عن عدد المستخدمين والأدوار بعد seeding.
- جرب تسجيل الدخول من Flutter.
- تأكد أن الخطأ `The provided credentials are invalid` لا يظهر عند استخدام بيانات صحيحة.

---

## البرومبت 21: تنظيف بيانات الإنتاج قبل تطبيق القيود المالية

قبل تشغيل migrations القيود الجديدة على بيانات حقيقية، افحص ونظف البيانات المخالفة بدل كسر الترقية.

المطلوب:
- اكتب SQL أو Artisan command لفحص:
  - duplicate invoice numbers.
  - duplicate supplier invoice numbers لنفس المورد.
  - negative amounts.
  - invoices بدون items.
  - payments بدون invoice أو patient.
  - purchases بدون supplier.
  - purchase items بدون purchase.
  - journal entries غير متوازنة.
  - purchases أو supplier payments بدون journal entries.
- أضف تقرير dry-run لا يعدل البيانات.
- أضف وضع إصلاح اختياري فقط بعد تأكيد صريح.
- لا تطبق unique constraints أو check constraints قبل معرفة البيانات المخالفة.

التحقق:
- شغل الأمر على test DB.
- اعرض جدول بالمخالفات وعددها.
- شغل `php artisan test`.

---

## البرومبت 22: اختبار التزامن المالي على قاعدة بيانات حقيقية

اختبر أن منع التكرار و overpayment يعملان تحت ضغط concurrent requests وليس فقط في happy path.

المطلوب:
- راجع توليد أرقام الفواتير والإيصالات والمشتريات والقيود.
- راجع عمليات الدفع على نفس الفاتورة من طلبين متزامنين.
- راجع دفع المورد على نفس purchase من طلبين متزامنين.
- أضف tests أو integration tests تحاكي:
  - إنشاء فواتير كثيرة في نفس اللحظة.
  - إنشاء إيصالات كثيرة في نفس اللحظة.
  - دفعين متزامنين يؤديان إلى overpayment لو لم يوجد lock.
  - إنشاء فاتورتي شراء بنفس `supplier_invoice_number` لنفس المورد.
- إذا كانت SQLite لا تكفي لاختبار locks، وثق اختبار MySQL/PostgreSQL أو أضف test profile مناسب.

التحقق:
- لا توجد duplicate numbers.
- لا يوجد overpayment بعد concurrent requests.
- `php artisan test` ينجح.

---

## البرومبت 23: إقفال الفترات المالية ومنع تعديل الماضي

أضف سياسة accounting periods حتى لا يتم تعديل فواتير أو مدفوعات قديمة بعد إغلاق فترة مالية.

المطلوب:
- أضف جدول أو إعداد للفترات المالية إن لم يكن موجودًا.
- امنع إنشاء أو تعديل أو إلغاء العمليات المالية داخل فترة مغلقة:
  - invoices.
  - payments.
  - purchases.
  - supplier payments.
  - expenses.
  - journal entries.
- اسمح فقط بقيود عكسية أو adjustments بتاريخ فترة مفتوحة حسب السياسة.
- أضف صلاحية خاصة لإغلاق أو فتح فترة.
- أضف audit log عند إغلاق أو إعادة فتح فترة.

التحقق:
- test يمنع تعديل فاتورة في فترة مغلقة.
- test يمنع حذف/إلغاء دفعة في فترة مغلقة.
- test يسمح بقيد adjustment في فترة مفتوحة.
- `php artisan test`.

---

## البرومبت 24: مراقبة مالية وتنبيهات تشغيلية

أضف فحوصات مراقبة تساعد على اكتشاف الانحرافات المالية بعد التشغيل.

المطلوب:
- أضف command يومي أو endpoint إداري يفحص:
  - invoice total mismatch.
  - remaining mismatch.
  - payment status mismatch.
  - supplier balance mismatch.
  - orphan financial records.
  - journal entries غير متوازنة.
  - purchases أو supplier payments بلا journal entry.
- أضف logging واضح عند اكتشاف مشكلة.
- أضف report مختصر يعرض آخر نتيجة فحص.
- لا تصلح البيانات تلقائيًا بدون approval.

التحقق:
- test لحالة mismatch وهمية ويتأكد أن الفحص يلتقطها.
- test لحالة سليمة ويرجع صفر مشاكل.
- `php artisan test`.

---

## البرومبت 25: مراجعة Runtime كاملة بعد الدخول

بعد إصلاح الدخول والتنقل، نفذ فحص تشغيل حقيقي للشاشات الأساسية.

المطلوب:
- شغل backend.
- شغل Flutter.
- سجل الدخول باستخدام admin.
- افتح الصفحات:
  - dashboard.
  - patients.
  - appointments.
  - visits.
  - invoices.
  - payments.
  - inventory.
  - purchases.
  - suppliers.
  - reports.
  - settings.
  - users and roles.
- سجل أي crash أو API error أو شاشة فارغة غير مفسرة.
- افحص أن الصلاحيات لا تخفي كل التنقل للـ Admin.
- افحص أن رسائل الخطأ المالية تظهر بوضوح عند رفض Backend للبيانات.

التحقق:
- `flutter test`.
- `flutter analyze`.
- `php artisan test`.
- تقرير مختصر بالمشاكل المتبقية بعد التشغيل اليدوي.
