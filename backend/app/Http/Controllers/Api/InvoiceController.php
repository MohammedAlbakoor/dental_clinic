<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Accounting\StoreInvoiceRequest;
use App\Http\Requests\Accounting\StorePaymentRequest;
use App\Http\Requests\Accounting\UpdateInvoiceRequest;
use App\Http\Resources\InvoiceAttachmentResource;
use App\Http\Resources\InvoiceResource;
use App\Http\Resources\PaymentResource;
use App\Models\Invoice;
use App\Models\InvoiceAttachment;
use App\Models\User;
use App\Rules\SafeAttachmentFile;
use App\Services\Accounting\AccountingService;
use App\Services\Documents\SimplePdfService;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use App\Support\SafeStoragePath;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\Response;

class InvoiceController extends ApiController
{
    public function __construct(
        private readonly AccountingService $accountingService,
        private readonly SimplePdfService $pdfService,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $invoices = Invoice::query()
            ->with(['patient', 'doctor', 'visit', 'items.visit', 'items.service', 'items.clinicalLabCase', 'payments.refundedPayment', 'attachments'])
            ->tap(fn (Builder $query) => $this->accessScope->applyInvoice($query, $request->user()))
            ->when($request->filled('patient_id'), fn (Builder $query) => $query->where('patient_id', $request->integer('patient_id')))
            ->when($request->filled('patient_uuid'), fn (Builder $query) => $query->whereHas('patient', fn (Builder $patientQuery) => $patientQuery->where('uuid', $request->string('patient_uuid')->toString())))
            ->when($request->filled('visit_uuid'), fn (Builder $query) => $query->whereHas('visit', fn (Builder $visitQuery) => $visitQuery->where('uuid', $request->string('visit_uuid')->toString())))
            ->when($request->filled('doctor_id'), fn (Builder $query) => $query->where('doctor_id', $request->integer('doctor_id')))
            ->when($request->filled('doctor_uuid'), fn (Builder $query) => $query->whereHas('doctor', fn (Builder $doctorQuery) => $doctorQuery->where('uuid', $request->string('doctor_uuid')->toString())))
            ->when($request->filled('branch_id'), fn (Builder $query) => $query->where('branch_id', $request->integer('branch_id')))
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->filled('from'), fn (Builder $query) => $query->where('invoice_date', '>=', $request->date('from')))
            ->when($request->filled('to'), fn (Builder $query) => $query->where('invoice_date', '<=', $request->date('to')))
            ->latest('invoice_date');

        $paginated = $invoices
            ->paginate($this->perPage($request))
            ->through(fn (Invoice $invoice): InvoiceResource => new InvoiceResource($invoice));

        return ApiResponse::paginated($paginated, meta: [
            'statuses' => config('accounting.invoice_statuses'),
            'discount_types' => config('accounting.discount_types'),
            'payment_methods' => config('accounting.payment_methods'),
        ]);
    }

    public function store(StoreInvoiceRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        abort_unless($this->accessScope->isDoctorAllowed($actor, $data['doctor_id'] ?? null), 404);
        $invoice = $this->accountingService->createInvoice($data, $actor);

        return ApiResponse::created(new InvoiceResource($invoice), 'Invoice created.');
    }

    public function show(Request $request, Invoice $invoice): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInvoice($invoice, $request->user()), 404);

        return ApiResponse::success(new InvoiceResource($invoice->load(['patient', 'doctor', 'visit', 'items.visit', 'items.service', 'items.clinicalLabCase', 'payments.refundedPayment', 'attachments'])));
    }

    public function pdf(Request $request, Invoice $invoice): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInvoice($invoice, $request->user()), 404);

        $invoice->loadMissing(['patient', 'doctor', 'visit', 'items.visit', 'items.service', 'items.clinicalLabCase', 'payments.refundedPayment', 'attachments']);
        $filename = ($invoice->invoice_number ?: 'invoice-'.$invoice->uuid).'.pdf';

        return ApiResponse::success([
            'filename' => $filename,
            'mime_type' => 'application/pdf',
            'content_base64' => base64_encode($this->pdfService->renderInvoice($invoice)),
        ], 'Invoice PDF generated.');
    }

    public function update(UpdateInvoiceRequest $request, Invoice $invoice): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInvoice($invoice, $request->user()), 404);

        if ($request->filled('sync_version') && $request->integer('sync_version') !== $invoice->sync_version) {
            return ApiResponse::error(
                message: 'Invoice has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new InvoiceResource($invoice->load(['patient', 'doctor', 'visit', 'items.visit', 'items.service', 'items.clinicalLabCase', 'payments.refundedPayment', 'attachments'])))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        abort_unless($this->accessScope->isDoctorAllowed($actor, $data['doctor_id'] ?? null), 404);
        $invoice = $this->accountingService->updateInvoice($invoice, $data, $actor);

        return ApiResponse::success(new InvoiceResource($invoice), 'Invoice updated.');
    }

    public function destroy(Request $request, Invoice $invoice): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInvoice($invoice, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->accountingService->deleteInvoice($invoice, $actor, $request->string('reason')->toString() ?: null);

        return ApiResponse::success(message: 'Invoice cancelled.');
    }

    public function payments(StorePaymentRequest $request, Invoice $invoice): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInvoice($invoice, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        $payment = $this->accountingService->createPayment($data, $actor, $invoice);

        return ApiResponse::created(new PaymentResource($payment), 'Payment received.');
    }

    public function attachments(Request $request, Invoice $invoice): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInvoice($invoice, $request->user()), 404);

        $attachments = $invoice->attachments()
            ->latest()
            ->paginate($this->perPage($request, default: 25, max: 100))
            ->through(fn (InvoiceAttachment $attachment): InvoiceAttachmentResource => new InvoiceAttachmentResource($attachment));

        return ApiResponse::paginated($attachments);
    }

    public function storeAttachment(Request $request, Invoice $invoice): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInvoice($invoice, $request->user()), 404);

        $data = $request->validate([
            'file' => ['required', 'file', 'max:20480', new SafeAttachmentFile],
            'title' => ['nullable', 'string', 'max:255'],
        ]);

        $file = $data['file'];
        $path = $file->store("invoice_attachments/{$invoice->uuid}", 'local');
        $attachment = $invoice->attachments()->create([
            'title' => $data['title'] ?? null,
            'original_filename' => SafeAttachmentFile::cleanOriginalName($file),
            'stored_filename' => basename($path),
            'mime_type' => $file->getMimeType(),
            'file_size' => $file->getSize() ?: 0,
            'storage_disk' => 'local',
            'storage_path' => $path,
            'uploaded_by' => $request->user()?->id,
            'sync_version' => 1,
        ]);

        return ApiResponse::created(
            new InvoiceAttachmentResource($attachment->load('invoice')),
            'Invoice attachment uploaded.'
        );
    }

    public function downloadAttachment(InvoiceAttachment $invoiceAttachment)
    {
        abort_unless($this->accessScope->canAccessInvoiceAttachment($invoiceAttachment, request()->user()), 404);
        abort_unless(SafeStoragePath::isPrivateArtifactPath(
            $invoiceAttachment->storage_disk,
            $invoiceAttachment->storage_path,
            ['invoice_attachments/'],
        ), 404);
        abort_unless(Storage::disk($invoiceAttachment->storage_disk)->exists($invoiceAttachment->storage_path), 404);

        return Storage::disk($invoiceAttachment->storage_disk)
            ->download($invoiceAttachment->storage_path, SafeAttachmentFile::cleanDownloadName($invoiceAttachment->original_filename));
    }

    public function destroyAttachment(Request $request, InvoiceAttachment $invoiceAttachment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInvoiceAttachment($invoiceAttachment, $request->user()), 404);

        if (SafeStoragePath::isPrivateArtifactPath(
            $invoiceAttachment->storage_disk,
            $invoiceAttachment->storage_path,
            ['invoice_attachments/'],
        )) {
            Storage::disk($invoiceAttachment->storage_disk)->delete($invoiceAttachment->storage_path);
        }
        $invoiceAttachment->delete();

        return ApiResponse::success(message: 'Invoice attachment deleted.');
    }

    private function money(mixed $value): string
    {
        return number_format((float) $value, 2);
    }
}
