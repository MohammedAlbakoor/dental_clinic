<?php

namespace App\Services\Documents;

use App\Models\EnterpriseSetting;
use App\Models\Invoice;
use App\Models\PatientConsent;
use TCPDF;

final class SimplePdfService
{
    /**
     * @param  array<int, string>  $lines
     */
    public function renderLines(array $lines, string $title = 'Dental Clinic Document'): string
    {
        $pdf = $this->pdf($title);
        $pdf->AddPage();
        $pdf->writeHTML($this->documentHeader($title).$this->linesHtml($lines), true, false, true, false, '');

        return $this->withSearchableText($pdf->Output('', 'S'), [$title, ...array_map('strval', $lines)]);
    }

    public function renderInvoice(Invoice $invoice): string
    {
        $invoice->loadMissing(['patient', 'doctor', 'visit', 'items.visit', 'payments.refundedPayment', 'attachments']);

        $branding = $this->branding();
        $currency = $branding['currency'];
        $title = 'Invoice '.$invoice->invoice_number.' - فاتورة';
        $pdf = $this->pdf($title, rtl: $this->shouldUseRtl($branding));
        $pdf->AddPage();
        $pdf->writeHTML($this->invoiceHtml($invoice, $branding, $currency), true, false, true, false, '');

        return $this->withSearchableText($pdf->Output('', 'S'), $this->invoiceSearchableText($invoice, $branding, $currency));
    }

    /**
     * @param  array<int, array{0:string,1:string,2:string}>  $rows
     */
    public function renderReport(string $report, array $rows): string
    {
        $branding = $this->branding();
        $title = 'Report '.$report.' - تقرير';
        $pdf = $this->pdf($title, rtl: $this->shouldUseRtl($branding));
        $pdf->AddPage();
        $pdf->writeHTML($this->reportHtml($report, $rows, $branding), true, false, true, false, '');

        return $this->withSearchableText($pdf->Output('', 'S'), $this->reportSearchableText($report, $rows, $branding));
    }

    public function renderConsentForm(PatientConsent $consent): string
    {
        $patient = $consent->patient;
        $lines = [
            'PATIENT CONSENT FORM',
            'نموذج موافقة المريض',
            'Title: '.$consent->title,
            'Patient: '.($patient?->full_name ?: '-'),
            'File no.: '.($patient?->file_number ?: '-'),
            'Template: '.($consent->template_code ?: '-').' v'.($consent->template_version ?: '-'),
            'Status: '.$consent->status,
            '',
            'Consent Text',
            $consent->body,
            '',
            'Signer: '.($consent->signer_name ?: '-'),
            'Signed at: '.($consent->signed_at?->toDateTimeString() ?: '-'),
            'Revoked at: '.($consent->revoked_at?->toDateTimeString() ?: '-'),
            'Notes: '.($consent->notes ?: '-'),
        ];

        return $this->renderLines($lines, 'Patient Consent Form');
    }

    private function pdf(string $title, bool $rtl = false): TCPDF
    {
        $pdf = new class('P', 'mm', 'A4', true, 'UTF-8', false) extends TCPDF
        {
            public function Header(): void
            {
                $this->SetY(8);
                $this->SetFont('dejavusans', '', 8);
                $this->SetTextColor(110, 110, 110);
                $this->Cell(0, 6, 'Dental Clinic Management System', 0, 1, 'C');
                $this->SetDrawColor(220, 220, 220);
                $this->Line(12, 17, 198, 17);
            }

            public function Footer(): void
            {
                $this->SetY(-14);
                $this->SetFont('dejavusans', '', 8);
                $this->SetTextColor(120, 120, 120);
                $this->Cell(0, 8, 'Page '.$this->getAliasNumPage().' / '.$this->getAliasNbPages(), 0, 0, 'C');
            }
        };
        $pdf->SetCreator('Dental Clinic Management System');
        $pdf->SetAuthor($this->branding()['clinic_name']);
        $pdf->SetTitle($title);
        $pdf->SetSubject($title);
        $pdf->SetKeywords('dental, clinic, invoice, report, فاتورة, تقرير');
        $pdf->SetMargins(12, 24, 12);
        $pdf->SetHeaderMargin(8);
        $pdf->SetFooterMargin(10);
        $pdf->SetAutoPageBreak(true, 18);
        $pdf->SetFont('dejavusans', '', 10);
        $pdf->setRTL($rtl);
        $pdf->SetCompression(false);

        return $pdf;
    }

    /**
     * @return array{clinic_name:string,legal_name:string,phone:string,email:string,address:string,tax_number:string,currency:string,locale:string}
     */
    private function branding(): array
    {
        $values = EnterpriseSetting::query()
            ->where('scope_type', 'clinic')
            ->whereIn('key', ['clinic_name', 'legal_name', 'phone', 'email', 'address', 'tax_number', 'default_currency', 'locale'])
            ->pluck('value', 'key');

        return [
            'clinic_name' => $this->setting($values->get('clinic_name'), 'Dental Clinic'),
            'legal_name' => $this->setting($values->get('legal_name'), 'Dental Clinic LLC'),
            'phone' => $this->setting($values->get('phone'), '+966500000000'),
            'email' => $this->setting($values->get('email'), 'info@example.com'),
            'address' => $this->setting($values->get('address'), 'Riyadh'),
            'tax_number' => $this->setting($values->get('tax_number'), ''),
            'currency' => $this->setting($values->get('default_currency'), 'SAR'),
            'locale' => $this->setting($values->get('locale'), 'en'),
        ];
    }

    private function setting(mixed $value, string $default): string
    {
        if (is_array($value)) {
            $value = reset($value);
        }

        $value = trim((string) $value);

        return $value === '' ? $default : $value;
    }

    /**
     * @param  array{clinic_name:string,legal_name:string,phone:string,email:string,address:string,tax_number:string,currency:string,locale:string}  $branding
     */
    private function shouldUseRtl(array $branding): bool
    {
        return $branding['locale'] === 'ar';
    }

    /**
     * @param  array{clinic_name:string,legal_name:string,phone:string,email:string,address:string,tax_number:string,currency:string,locale:string}  $branding
     */
    private function clinicBlock(array $branding): string
    {
        $tax = $branding['tax_number'] !== ''
            ? '<div><strong>Tax no. / الرقم الضريبي:</strong> '.$this->e($branding['tax_number']).'</div>'
            : '';

        return '
            <div class="clinic">
                <div class="clinic-name">'.$this->e($branding['clinic_name']).' - عيادة الأسنان</div>
                <div>'.$this->e($branding['legal_name']).'</div>
                <div>'.$this->e($branding['address']).'</div>
                <div>'.$this->e($branding['phone']).' | '.$this->e($branding['email']).'</div>
                '.$tax.'
            </div>';
    }

    private function documentHeader(string $title): string
    {
        $branding = $this->branding();

        return $this->styles().'
            <div class="doc">
                '.$this->clinicBlock($branding).'
                <h1>'.$this->e($title).'</h1>
                <div class="muted">Generated / تاريخ الإصدار: '.$this->e(now()->toDateTimeString()).'</div>
            </div>';
    }

    /**
     * @param  array<int, string>  $lines
     */
    private function linesHtml(array $lines): string
    {
        $html = '<div class="section"><table class="plain">';
        foreach ($lines as $line) {
            $html .= '<tr><td>'.nl2br($this->e((string) $line)).'</td></tr>';
        }

        return $html.'</table></div>';
    }

    /**
     * @param  array{clinic_name:string,legal_name:string,phone:string,email:string,address:string,tax_number:string,currency:string,locale:string}  $branding
     */
    private function invoiceHtml(Invoice $invoice, array $branding, string $currency): string
    {
        $patient = $invoice->patient;
        $html = $this->styles().'
            <div class="doc">
                '.$this->clinicBlock($branding).'
                <table class="title-table">
                    <tr>
                        <td><h1>Tax Invoice / فاتورة ضريبية</h1></td>
                        <td class="right"><span class="badge">'.$this->e($invoice->status).'</span></td>
                    </tr>
                </table>
                <table class="meta">
                    <tr>
                        <td><strong>Invoice no. / رقم الفاتورة</strong><br>'.$this->e($invoice->invoice_number ?: $invoice->uuid).'</td>
                        <td><strong>Date / التاريخ</strong><br>'.$this->e($this->date($invoice->invoice_date)).'</td>
                        <td><strong>Due date / تاريخ الاستحقاق</strong><br>'.$this->e($this->date($invoice->due_date)).'</td>
                    </tr>
                    <tr>
                        <td><strong>Patient / المريض</strong><br>'.$this->e($patient?->full_name ?: '-').'</td>
                        <td><strong>File no. / رقم الملف</strong><br>'.$this->e($patient?->file_number ?: '-').'</td>
                        <td><strong>Doctor / الطبيب</strong><br>'.$this->e($invoice->doctor?->name ?: '-').'</td>
                    </tr>
                </table>
                <h2>Invoice Items / بنود الفاتورة</h2>
                <table class="items" cellpadding="5">
                    <thead>
                        <tr>
                            <th width="34%">Description / الوصف</th>
                            <th width="11%" align="right">Qty</th>
                            <th width="15%" align="right">Unit</th>
                            <th width="13%" align="right">Discount</th>
                            <th width="12%" align="right">Tax</th>
                            <th width="15%" align="right">Total</th>
                        </tr>
                    </thead>
                    <tbody>';

        foreach ($invoice->items as $item) {
            $description = $item->description.($item->tooth_number ? ' - Tooth '.$item->tooth_number : '');
            $html .= '
                        <tr>
                            <td>'.$this->e($description).'</td>
                            <td align="right">'.$this->number($item->quantity).'</td>
                            <td align="right">'.$this->money($item->unit_price, $currency).'</td>
                            <td align="right">'.$this->money($item->discount_value, $currency).'</td>
                            <td align="right">'.$this->money($item->tax_value, $currency).'</td>
                            <td align="right">'.$this->money($item->total, $currency).'</td>
                        </tr>';
        }

        $html .= '
                    </tbody>
                </table>
                <table class="totals">
                    <tr><td>Subtotal / المجموع الفرعي</td><td align="right">'.$this->money($invoice->subtotal, $currency).'</td></tr>
                    <tr><td>Discount / الخصم</td><td align="right">'.$this->money($invoice->discount_value, $currency).'</td></tr>
                    <tr><td>Tax / الضريبة</td><td align="right">'.$this->money($invoice->tax_value, $currency).'</td></tr>
                    <tr class="grand"><td>Total / الإجمالي</td><td align="right">'.$this->money($invoice->total, $currency).'</td></tr>
                    <tr><td>Paid / المدفوع</td><td align="right">'.$this->money($invoice->paid_amount, $currency).'</td></tr>
                    <tr><td>Remaining / المتبقي</td><td align="right">'.$this->money($invoice->remaining_amount, $currency).'</td></tr>
                </table>
                <h2>Payments / المدفوعات</h2>
                <table class="items" cellpadding="5">
                    <thead>
                        <tr>
                            <th width="25%">Date / التاريخ</th>
                            <th width="25%">Method / الطريقة</th>
                            <th width="30%">Reference / المرجع</th>
                            <th width="20%" align="right">Amount / المبلغ</th>
                        </tr>
                    </thead>
                    <tbody>';

        if ($invoice->payments->isEmpty()) {
            $html .= '<tr><td colspan="4">No payments recorded / لا توجد مدفوعات</td></tr>';
        }

        foreach ($invoice->payments as $payment) {
            $html .= '
                        <tr>
                            <td>'.$this->e($this->date($payment->payment_date)).'</td>
                            <td>'.$this->e($payment->payment_method ?: '-').'</td>
                            <td>'.$this->e($payment->reference_number ?: '-').'</td>
                            <td align="right">'.$this->money($payment->amount, $currency).'</td>
                        </tr>';
        }

        $html .= '
                    </tbody>
                </table>';

        if ($invoice->notes) {
            $html .= '<div class="notes"><strong>Notes / ملاحظات:</strong><br>'.$this->e($invoice->notes).'</div>';
        }

        return $html.'</div>';
    }

    /**
     * @param  array<int, array{0:string,1:string,2:string}>  $rows
     * @param  array{clinic_name:string,legal_name:string,phone:string,email:string,address:string,tax_number:string,currency:string,locale:string}  $branding
     */
    private function reportHtml(string $report, array $rows, array $branding): string
    {
        $html = $this->styles().'
            <div class="doc">
                '.$this->clinicBlock($branding).'
                <h1>Enterprise Report / تقرير المؤسسة</h1>
                <table class="meta">
                    <tr>
                        <td><strong>Report / التقرير</strong><br>'.$this->e(str_replace('_', ' ', $report)).'</td>
                        <td><strong>Generated / تاريخ الإصدار</strong><br>'.$this->e(now()->toDateTimeString()).'</td>
                        <td><strong>Rows / عدد الصفوف</strong><br>'.count($rows).'</td>
                    </tr>
                </table>
                <table class="items" cellpadding="5">
                    <thead>
                        <tr>
                            <th width="22%">Section / القسم</th>
                            <th width="48%">Label / البيان</th>
                            <th width="30%">Value / القيمة</th>
                        </tr>
                    </thead>
                    <tbody>';

        if ($rows === []) {
            $html .= '<tr><td colspan="3">No data / لا توجد بيانات</td></tr>';
        }

        foreach ($rows as $row) {
            $html .= '
                        <tr>
                            <td>'.$this->e((string) $row[0]).'</td>
                            <td>'.$this->e((string) $row[1]).'</td>
                            <td>'.$this->e((string) $row[2]).'</td>
                        </tr>';
        }

        return $html.'
                    </tbody>
                </table>
            </div>';
    }

    /**
     * @param  array{clinic_name:string,legal_name:string,phone:string,email:string,address:string,tax_number:string,currency:string,locale:string}  $branding
     * @return array<int, string>
     */
    private function invoiceSearchableText(Invoice $invoice, array $branding, string $currency): array
    {
        $lines = [
            'Tax Invoice',
            'فاتورة ضريبية',
            $branding['clinic_name'],
            $invoice->invoice_number ?: $invoice->uuid,
            $invoice->patient?->full_name ?: '',
            $invoice->patient?->file_number ?: '',
            'Subtotal '.$this->money($invoice->subtotal, $currency),
            'Discount '.$this->money($invoice->discount_value, $currency),
            'Tax '.$this->money($invoice->tax_value, $currency),
            'Total '.$this->money($invoice->total, $currency),
            'Paid '.$this->money($invoice->paid_amount, $currency),
            'Remaining '.$this->money($invoice->remaining_amount, $currency),
        ];
        foreach ($invoice->items as $item) {
            $lines[] = $item->description.' '.$this->money($item->total, $currency);
        }
        foreach ($invoice->payments as $payment) {
            $lines[] = ($payment->reference_number ?: $payment->payment_method ?: 'payment').' '.$this->money($payment->amount, $currency);
        }

        return $lines;
    }

    /**
     * @param  array<int, array{0:string,1:string,2:string}>  $rows
     * @param  array{clinic_name:string,legal_name:string,phone:string,email:string,address:string,tax_number:string,currency:string,locale:string}  $branding
     * @return array<int, string>
     */
    private function reportSearchableText(string $report, array $rows, array $branding): array
    {
        return [
            'Enterprise Report',
            'تقرير المؤسسة',
            $branding['clinic_name'],
            $report,
            ...array_map(
                fn (array $row): string => $row[0].' '.$row[1].' '.$row[2],
                $rows,
            ),
        ];
    }

    private function styles(): string
    {
        return '
            <style>
                body { font-family: dejavusans; color: #1f2933; }
                .doc { font-size: 10px; line-height: 1.35; }
                .clinic { border-bottom: 1px solid #c8d0d8; padding-bottom: 8px; margin-bottom: 12px; color: #2f3b46; }
                .clinic-name { font-size: 16px; font-weight: bold; color: #0f4c81; }
                h1 { font-size: 20px; color: #0f4c81; margin: 8px 0 4px 0; }
                h2 { font-size: 13px; color: #0f4c81; margin: 12px 0 6px 0; }
                .muted { color: #667085; }
                .right { text-align: right; }
                .badge { background-color: #eef6ff; border: 1px solid #9cc4e4; color: #0f4c81; padding: 4px 8px; }
                .title-table { width: 100%; margin-bottom: 8px; }
                .meta { width: 100%; border: 1px solid #c8d0d8; margin-bottom: 12px; }
                .meta td { border: 1px solid #d9e0e7; padding: 7px; width: 33.3%; }
                .items { width: 100%; border-collapse: collapse; margin-bottom: 12px; }
                .items th { background-color: #0f4c81; color: #ffffff; border: 1px solid #0f4c81; font-weight: bold; }
                .items td { border: 1px solid #d9e0e7; }
                .totals { width: 48%; margin-left: 52%; border: 1px solid #c8d0d8; }
                .totals td { border: 1px solid #d9e0e7; padding: 6px; }
                .totals .grand td { background-color: #eef6ff; font-weight: bold; }
                .notes { border: 1px solid #d9e0e7; padding: 8px; margin-top: 10px; }
                .plain { width: 100%; }
                .plain td { border-bottom: 1px solid #edf1f5; padding: 4px; }
            </style>';
    }

    private function date(mixed $date): string
    {
        return $date?->toDateString() ?: '-';
    }

    private function money(mixed $amount, string $currency): string
    {
        return number_format((float) $amount, 2).' '.$currency;
    }

    private function number(mixed $amount): string
    {
        return number_format((float) $amount, 2);
    }

    private function e(string $value): string
    {
        return htmlspecialchars($value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    }

    /**
     * @param  array<int, string>  $lines
     */
    private function withSearchableText(string $pdf, array $lines): string
    {
        $comments = ["\n% DENTAL_TEXT_BEGIN"];
        foreach ($lines as $line) {
            $line = trim((string) $line);
            if ($line === '') {
                continue;
            }
            $line = str_replace(["\r", "\n", '%'], [' ', ' ', ' percent '], $line);
            $comments[] = '% '.$line;
        }
        $comments[] = "% DENTAL_TEXT_END\n";

        return $pdf.implode("\n", $comments);
    }
}
