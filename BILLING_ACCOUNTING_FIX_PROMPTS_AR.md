# برومبتات إصلاح نظام الفواتير والموردين والمشتريات والمحاسبة

استخدم هذه البرومبتات بالترتيب، واحدًا تلو الآخر. لا تنتقل للبرومبت التالي قبل أن يتم تنفيذ السابق، تشغيل الاختبارات، وذكر الملفات التي تم تعديلها.

## البرومبت 1: تثبيت قواعد المال والقيود الأساسية في Backend

أريد إصلاح أساسيات الحسابات المالية في Backend قبل أي واجهة.

المطلوب:
- راجع `backend/app/Services/Accounting/AccountingService.php`.
- امنع دفع مبلغ أكبر من المتبقي في الفاتورة.
- امنع أي مبلغ سالب في الفواتير، البنود، الخصومات، الضرائب، والمدفوعات.
- امنع خصم بند أكبر من قيمة البند قبل الخصم.
- امنع خصم الفاتورة أكبر من subtotal.
- امنع إرسال `cashbox_id` و `bank_account_id` معًا لنفس الدفعة.
- اجعل حالة الفاتورة payment status مشتقة من المدفوعات فقط، ولا تسمح للواجهة بفرض حالة `paid` أو `partially_paid` يدويًا.
- عالج overpayment بشكل صحيح: إما رفضه أو سجله كرصيد عميل مقدم واضح، واختر الحل الأبسط والأكثر أمانًا الآن.
- تجنب استخدام `float/double` في حساب المال قدر الإمكان، واستخدم cents أو Decimal-style helpers داخل Laravel.
- عدّل Requests المناسبة مثل `StorePaymentRequest`, `UpdatePaymentRequest`, `StoreInvoiceRequest`, `UpdateInvoiceRequest`.
- أضف اختبارات Feature تغطي:
  - منع overpayment.
  - منع discount أكبر من subtotal.
  - منع line discount أكبر من line subtotal.
  - منع القيم السالبة.
  - منع cashbox و bank معًا.
  - عدم قبول invoice status غير مطابق للمدفوعات.

بعد التنفيذ:
- شغّل اختبارات Accounting.
- اذكر الملفات المعدلة.
- اشرح أي قرار محاسبي اتخذته.

## البرومبت 2: إصلاح تعديل وحذف الفواتير محاسبيًا

أريد إصلاح تعديل وحذف الفواتير بطريقة محاسبية صحيحة.

المطلوب:
- راجع `AccountingService::updateInvoice` و `AccountingService::deleteInvoice`.
- عند تعديل فاتورة لها قيد محاسبي سابق، لا تترك القيد القديم غير مطابق.
- نفّذ واحدًا من الحلول التالية بشكل واضح:
  - إنشاء reversal journal للقيد القديم ثم قيد جديد بالقيم المعدلة.
  - أو منع تعديل الحقول المالية بعد اعتماد الفاتورة أو بعد وجود دفعات.
- لا تسمح بحذف فاتورة عليها دفعات إلا عبر workflow إلغاء/void واضح.
- استبدل الحذف المالي الخطير بحالة `cancelled` أو `voided` مع قيد عكسي إذا لزم.
- تأكد أن حذف/إلغاء الفاتورة لا يترك مدفوعات مرتبطة بحالة غير مفهومة.
- أضف audit log يوضح من عدّل أو ألغى الفاتورة ولماذا.
- أضف اختبارات:
  - تعديل فاتورة بلا دفعات.
  - محاولة تعديل فاتورة عليها دفعات.
  - إلغاء فاتورة.
  - منع حذف فاتورة مدفوعة حذفًا عاديًا.
  - التأكد أن journal entries لا تختلف عن invoice total.

بعد التنفيذ:
- شغّل اختبارات Accounting.
- اعرض ملخصًا للتدفق المحاسبي الجديد.

## البرومبت 3: إصلاح أرقام الفواتير والإيصالات ومنع التكرار والتصادم

أريد إصلاح توليد أرقام الفواتير والإيصالات وسندات الشراء.

المطلوب:
- راجع توليد الأرقام في `AccountingService::invoiceNumber`, `receiptNumber`, `journalNumber` و `InventoryService::purchaseNumber`.
- لا تستخدم `count()+1` لأنه يسبب race condition.
- نفّذ آلية آمنة:
  - جدول sequences مستقل، أو
  - قفل transaction مناسب، أو
  - retry عند unique violation مع إعادة توليد الرقم.
- حافظ على الصيغة الحالية قدر الإمكان.
- تأكد أن `invoice_number`, `receipt_number`, `purchase_number`, `journal_number` لا تتكرر.
- أضف اختبارات تضمن عدم التكرار قدر الإمكان، واختبار retry إذا كان مناسبًا.

بعد التنفيذ:
- شغّل اختبارات Backend.
- اشرح هل الحل يعتمد على DB lock أو retry أو sequence.

## البرومبت 4: بناء نظام دفعات الموردين الحقيقي

أريد بناء Supplier Payments كامل في Backend وليس منطقًا محليًا في Flutter فقط.

المطلوب:
- أضف migration لجدول `supplier_payments`.
- الحقول المطلوبة:
  - uuid
  - supplier_id
  - purchase_id nullable
  - payment_date
  - payment_method
  - reference_number / voucher_number
  - amount
  - notes
  - cashbox_id nullable
  - bank_account_id nullable
  - created_by
  - updated_by
  - deleted_by nullable إن كان النظام يدعم ذلك
  - timestamps
  - soft deletes
- أضف Model و relationships مع Supplier و Purchase.
- أضف Service method لإضافة دفعة مورد.
- امنع المبلغ السالب.
- امنع دفع أكثر من المستحق إذا كانت الدفعة مرتبطة بفاتورة شراء محددة.
- حدّث `purchase.paid_amount`, `purchase.remaining_amount`, `purchase.status`.
- حدّث `supplier.current_balance`.
- أضف journal entries للدفعة:
  - Debit Accounts Payable
  - Credit Cash/Bank
- أضف Audit Log.
- أضف API:
  - list supplier payments
  - create supplier payment
  - show
  - update إن كان آمنًا
  - delete/void مع reversal
- أضف permissions دقيقة لدفعات الموردين.
- أضف Tests تغطي:
  - دفع جزئي لمورد.
  - دفع كامل.
  - منع overpayment.
  - حذف/إلغاء دفعة مورد وإرجاع الرصيد.
  - ظهور الدفعة في كشف المورد.

بعد التنفيذ:
- شغّل اختبارات Inventory و Accounting.
- اذكر الجداول والـ APIs الجديدة.

## البرومبت 5: ترحيل فواتير الشراء محاسبيًا إلى الذمم الدائنة والمخزون

أريد جعل فواتير الشراء تؤثر محاسبيًا بشكل صحيح.

المطلوب:
- راجع `backend/app/Services/Inventory/InventoryService.php`.
- عند إنشاء فاتورة شراء:
  - حدّث المخزون كما هو حاليًا.
  - أنشئ journal entry للمشتريات/المخزون والذمم الدائنة.
  - إذا كان هناك `paid_amount`، سجله كدفعة مورد فعلية أو قيد Cash/Bank واضح.
- لا تترك `paid_amount` رقمًا داخل purchase فقط دون حركة مالية.
- أضف support للشراء الآجل بشكل واضح:
  - total_amount
  - paid_amount
  - remaining_amount
  - status
  - due_date إن لم يكن موجودًا.
- أضف منع تكرار `supplier_invoice_number` لنفس المورد.
- أضف migration unique index على `(supplier_id, supplier_invoice_number)` مع مراعاة القيم null.
- أضف اختبارات:
  - إنشاء فاتورة شراء آجلة.
  - إنشاء فاتورة شراء مدفوعة جزئيًا.
  - إنشاء فاتورة شراء مدفوعة بالكامل.
  - منع تكرار فاتورة المورد.
  - التأكد من journal entries.
  - التأكد من supplier balance.

بعد التنفيذ:
- شغّل اختبارات Inventory و Accounting.
- قارن purchase total مع journal totals.

## البرومبت 6: إضافة تعديل/إلغاء فواتير الشراء مع عكس المخزون والحسابات

أريد دعم تعديل وإلغاء فواتير الشراء بدون كسر المخزون أو الموردين.

المطلوب:
- أضف APIs لتعديل وإلغاء/حذف فاتورة شراء.
- لا تستخدم حذف نهائي لعملية مالية.
- إذا تم تعديل بنود الشراء:
  - احسب الفرق في المخزون.
  - أضف inventory movements عكسية أو adjustments واضحة.
  - حدّث supplier balance.
  - حدّث journal entries عبر reversal ثم قيد جديد.
- إذا كانت الفاتورة عليها دفعات مورد:
  - امنع التعديل المالي أو اطلب workflow reversal واضح.
- أضف audit log لكل تعديل أو إلغاء.
- أضف tests:
  - تعديل purchase بلا دفعات.
  - منع تعديل purchase عليها دفعات.
  - إلغاء purchase وإرجاع المخزون.
  - التأكد من supplier balance بعد الإلغاء.
  - التأكد من القيود العكسية.

بعد التنفيذ:
- شغّل اختبارات Inventory.
- اشرح سياسة التعديل بعد الدفع.

## البرومبت 7: إصلاح واجهة الفواتير والمدفوعات في Flutter

أريد إصلاح واجهة الفواتير والمدفوعات بحيث لا تسمح بإدخال بيانات محاسبية خاطئة.

المطلوب:
- راجع:
  - `lib/features/accounting/presentation/widgets/create_invoice_dialog.dart`
  - `lib/features/accounting/presentation/widgets/receive_payment_dialog.dart`
  - صفحات تفاصيل الفاتورة والمدفوعات.
- أزل أو عطّل اختيار حالة الدفع اليدوي من شاشة إنشاء/تعديل الفاتورة، إلا للحالات الإدارية المسموحة مثل cancelled/void إن كانت مدعومة.
- اجعل حالة الدفع تعرض نتيجة Backend فقط.
- امنع إدخال دفعة أكبر من المتبقي في الواجهة، مع بقاء Backend هو المصدر النهائي للحماية.
- لا تسمح باختيار cashbox و bank معًا.
- اربط invoice items بالخدمة/الزيارة/الخطة العلاجية عند توفرها بدل إدخال يدوي فقط.
- أضف رسائل خطأ واضحة عند رفض Backend للبيانات المالية.
- تأكد أن الطباعة/تحميل PDF يعملان من بيانات Backend الحقيقية.
- أضف أو حدّث اختبارات Flutter/Widget حسب المتاح.

بعد التنفيذ:
- شغّل `flutter test` إن كان متاحًا.
- اذكر أي قيود UX بقيت.

## البرومبت 8: إصلاح واجهة الموردين والمشتريات ودفعات الموردين

أريد إصلاح واجهة الموردين والمشتريات لتستخدم Backend الحقيقي.

المطلوب:
- راجع:
  - `lib/features/inventory/data/repositories/inventory_repository.dart`
  - `lib/features/inventory/data/datasources/inventory_remote_data_source.dart`
  - `lib/features/inventory/data/datasources/inventory_local_data_source.dart`
  - صفحات الموردين والمشتريات.
- أزل منطق `recordSupplierPayment` المحلي أو اجعله يستدعي API الحقيقي الجديد.
- أضف remote datasource methods لدفعات الموردين.
- أضف UI لإضافة دفعة مورد مرتبطة بفاتورة شراء أو بالحساب العام للمورد.
- أضف واجهة كشف حساب مورد حقيقية من Backend.
- أضف تعديل مورد وحذف/تعطيل مورد حسب الصلاحيات.
- أضف حقول المورد الناقصة:
  - العنوان
  - الرقم الضريبي
  - الملاحظات
- أضف multi-line purchase invoice UI بدل بند واحد فقط.
- أضف due date, shipping, additional expenses, item discount/tax إذا تم دعمها في Backend.
- أصلح أي نصوص عربية تالفة encoding/mojibake.

بعد التنفيذ:
- شغّل اختبارات Flutter.
- تأكد أن Supplier Details لا تعتمد على حسابات محلية غير موثوقة.

## البرومبت 9: إصلاح التقارير المالية والمطابقة مع دفتر الأستاذ

أريد إصلاح التقارير المالية حتى لا تختلف عن الفواتير والمدفوعات والقيود.

المطلوب:
- راجع:
  - `backend/app/Http/Controllers/Api/FinancialReportController.php`
  - `backend/app/Services/Reports/ReportingEngine.php`
  - `backend/app/Services/Reports/ReportExportService.php`
- اجعل تقارير الإيرادات والذمم تعتمد على مصدر محاسبي موحد.
- وضّح هل التقرير Cash Basis أو Accrual Basis.
- لا تجمع unallocated payments كإيراد نهائي.
- أضف تقارير:
  - supplier balances
  - purchase invoices
  - supplier payments
  - accounts payable aging
  - invoice/payment reconciliation
- أصلح أي أعمدة خاطئة مثل استخدام category field غير موجود إن وجد.
- اجعل export/download حقيقيًا، وخصوصًا XLSX إذا كان الاسم XLSX.
- أضف اختبارات:
  - تقرير الفواتير يساوي بيانات الفواتير.
  - تقرير المدفوعات يساوي payments.
  - تقرير الذمم لا يحسب الدفعات غير المخصصة كإيراد.
  - تقرير الموردين يساوي purchases - supplier payments.
  - export ثم download.

بعد التنفيذ:
- شغّل Tests للتقارير.
- اعرض مقارنة reconciliation مختصرة.

## البرومبت 10: تشديد قاعدة البيانات والقيود والعلاقات

أريد مراجعة migrations/schema المالية وتشديدها.

المطلوب:
- راجع migrations الخاصة بـ:
  - invoices
  - invoice_items
  - payments
  - suppliers
  - purchases
  - purchase_items
  - inventory_movements
  - journal_entries
  - audit_logs
- أضف أو عدّل القيود حيث يلزم:
  - check constraints للقيم غير السالبة.
  - foreign keys لا تسبب حذف مالي خطير.
  - indexes على الحقول المستخدمة في التقارير والبحث.
  - unique constraints للأرقام المهمة.
  - nullable فقط حيث منطقي محاسبيًا.
- راجع `cascadeOnDelete` و `nullOnDelete` في الجداول المالية.
- استبدل أي cascade خطير بـ restrict أو soft-delete workflow إن كان مناسبًا.
- أضف `created_by`, `updated_by`, `deleted_by` حيث يلزم للعمليات المالية.
- أضف migration آمن لا يكسر البيانات الحالية.
- أضف tests أو schema assertions حسب الممكن.

بعد التنفيذ:
- شغّل migrations على test DB.
- شغّل اختبارات Backend.
- اذكر أي بيانات قد تحتاج تنظيف قبل تطبيق unique constraints.

## البرومبت 11: إصلاح الصلاحيات المالية بالكامل

أريد تدقيق وإصلاح صلاحيات الفواتير والمدفوعات والموردين والمشتريات.

المطلوب:
- راجع `backend/app/Support/Permissions/PermissionKey.php` و `backend/routes/api.php`.
- أضف صلاحيات دقيقة لكل عملية:
  - invoice create/update/delete/void/export
  - payment create/update/delete/refund
  - supplier create/update/delete/view ledger
  - purchase create/update/void
  - supplier payment create/update/void
  - financial reports view/export
- تأكد أن الأزرار في Flutter تختفي أو تتعطل حسب الصلاحيات.
- تأكد أن API نفسه محمي حتى لو تم استدعاؤه مباشرة.
- أضف tests:
  - مستخدم بلا صلاحية لا ينشئ فاتورة.
  - مستخدم بلا صلاحية لا يحذف دفعة.
  - مستخدم بلا صلاحية لا يرى التقارير.
  - مستخدم بلا صلاحية لا يدفع لمورد.

بعد التنفيذ:
- شغّل اختبارات permissions.
- اذكر الصلاحيات الجديدة.

## البرومبت 12: إصلاح Offline Sync ومنع تجاوز Business Logic

أريد إصلاح الـ offline sync حتى لا يكتب بيانات مالية مباشرة بدون Services.

المطلوب:
- راجع local datasources و sync logic الخاصة بـ accounting/inventory.
- لا تسمح للـ sync العام أن يحفظ purchases/suppliers/payments مباشرة بطريقة تتجاوز:
  - InventoryService
  - AccountingService
  - validations
  - journal entries
  - inventory movements
- اجعل sync للعمليات المالية يرسل command/API domain-level مثل:
  - create invoice
  - create payment
  - create purchase
  - create supplier payment
- عالج حالات التعارض:
  - invoice already paid
  - purchase number duplicate
  - supplier invoice duplicate
  - stock changed
- أضف tests أو integration tests تغطي:
  - إنشاء purchase offline ثم sync والتأكد من stock + supplier balance + journal.
  - إنشاء payment offline ثم sync والتأكد من invoice status.
  - فشل sync لا يترك record نصف مكتمل.

بعد التنفيذ:
- شغّل Backend و Flutter tests الممكنة.
- اشرح مسار sync الجديد.

## البرومبت 13: Audit Trail كامل للعمليات المالية

أريد جعل Audit Trail كافيًا للمراجعة المالية.

المطلوب:
- راجع `audit_logs` واستخدامه في الخدمات.
- أضف audit لكل:
  - إنشاء/تعديل/إلغاء فاتورة.
  - إنشاء/تعديل/إلغاء دفعة.
  - refund.
  - إنشاء/تعديل/تعطيل مورد.
  - إنشاء/تعديل/إلغاء فاتورة شراء.
  - إنشاء/تعديل/إلغاء دفعة مورد.
  - export/download للتقارير المالية إن كان مطلوبًا أمنيًا.
- يجب أن يحتوي audit على:
  - user_id
  - action
  - entity type/id
  - before/after values للحقول المالية المهمة
  - reason إذا كانت عملية إلغاء أو تعديل مالي
  - timestamp
- أضف API أو تقرير لعرض audit للفاتورة/المورد.
- أضف tests للتأكد من تسجيل audit.

بعد التنفيذ:
- شغّل الاختبارات.
- اعرض مثال audit log قبل/بعد.

## البرومبت 14: اختبارات شاملة قبل اعتبار النظام المالي جاهزًا

أريد إضافة حزمة اختبارات شاملة للفواتير والموردين والمشتريات والمحاسبة.

المطلوب:
- اجمع كل الثغرات التي تم إصلاحها واكتب لها Tests واضحة.
- يجب أن تغطي:
  - إنشاء فاتورة بحساب صحيح.
  - إضافة دفعة جزئية.
  - إضافة دفعة كاملة.
  - منع overpayment.
  - حذف/إلغاء دفعة وتحديث الرصيد.
  - تعديل فاتورة وإعادة الحساب أو منعه حسب السياسة.
  - منع discount أكبر من الإجمالي.
  - منع القيم السالبة.
  - إنشاء فاتورة شراء.
  - دفع جزء من فاتورة شراء.
  - تحديث رصيد المورد.
  - منع حذف مورد لديه فواتير.
  - منع تكرار رقم فاتورة المورد.
  - صلاحيات حذف فاتورة.
  - صلاحيات التقارير المالية.
  - تصدير وتحميل الفواتير والتقارير.
  - عدم اختلاف التقارير عن البيانات الأصلية.
  - rollback عند فشل عملية داخل transaction.
- رتّب الاختبارات في ملفات Feature مناسبة.
- لا تكتف باختبارات happy path.

بعد التنفيذ:
- شغّل كل اختبارات Backend.
- شغّل Flutter tests إن وجدت.
- اعرض coverage المنطقي: ما الذي صار محميًا وما الذي بقي.

## البرومبت 15: مراجعة نهائية وإصدار تقرير جاهزية مالي

أريد مراجعة نهائية بعد تنفيذ كل الإصلاحات.

المطلوب:
- أعد فحص:
  - invoices
  - payments
  - suppliers
  - purchases
  - supplier payments
  - inventory movements
  - journal entries
  - reports
  - permissions
  - exports
  - audit logs
- نفّذ queries للتحقق من:
  - invoices total = sum items - discounts + tax.
  - remaining = total - paid.
  - payment status مطابق للمدفوعات.
  - supplier balance = opening + purchases remaining - supplier payments حسب السياسة.
  - لا توجد orphan records.
  - لا توجد duplicate invoice numbers.
  - لا توجد duplicate supplier invoice numbers لنفس المورد.
  - لا توجد amounts سالبة غير مسموحة.
  - كل purchase لها journal entry.
  - كل supplier payment لها journal entry.
- شغّل كامل الاختبارات.
- أعطني تقريرًا نهائيًا يحتوي:
  - Financial Readiness Score جديد من 100.
  - هل النظام صالح للاستخدام الحقيقي؟
  - المشاكل المتبقية إن وجدت.
  - الملفات المعدلة.
  - الجداول المعدلة.
  - APIs الجديدة أو المعدلة.
  - الاختبارات التي أضيفت.
  - أي مخاطر تشغيلية متبقية.

لا تعتبر المهمة مكتملة إلا إذا كانت النتائج مدعومة باختبارات أو queries واضحة.
