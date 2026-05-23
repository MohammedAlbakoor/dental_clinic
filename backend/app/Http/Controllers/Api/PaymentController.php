<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Accounting\RefundPaymentRequest;
use App\Http\Requests\Accounting\StorePaymentRequest;
use App\Http\Requests\Accounting\UpdatePaymentRequest;
use App\Http\Resources\PaymentResource;
use App\Models\Payment;
use App\Models\User;
use App\Services\Accounting\AccountingService;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class PaymentController extends ApiController
{
    public function __construct(
        private readonly AccountingService $accountingService,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $payments = Payment::query()
            ->with(['patient', 'invoice', 'cashbox', 'bankAccount', 'refundedPayment'])
            ->tap(fn (Builder $query) => $this->accessScope->applyPayment($query, $request->user()))
            ->when($request->filled('patient_uuid'), fn (Builder $query) => $query->whereHas('patient', fn (Builder $patientQuery) => $patientQuery->where('uuid', $request->string('patient_uuid')->toString())))
            ->when($request->filled('invoice_uuid'), fn (Builder $query) => $query->whereHas('invoice', fn (Builder $invoiceQuery) => $invoiceQuery->where('uuid', $request->string('invoice_uuid')->toString())))
            ->when($request->filled('visit_uuid'), fn (Builder $query) => $query->whereHas('invoice.visit', fn (Builder $visitQuery) => $visitQuery->where('uuid', $request->string('visit_uuid')->toString())))
            ->when($request->filled('branch_id'), fn (Builder $query) => $query->where('branch_id', $request->integer('branch_id')))
            ->when($request->filled('payment_method'), fn (Builder $query) => $query->where('payment_method', $request->string('payment_method')->toString()))
            ->when($request->filled('from'), fn (Builder $query) => $query->where('payment_date', '>=', $request->date('from')))
            ->when($request->filled('to'), fn (Builder $query) => $query->where('payment_date', '<=', $request->date('to')))
            ->latest('payment_date');

        $paginated = $payments
            ->paginate($this->perPage($request))
            ->through(fn (Payment $payment): PaymentResource => new PaymentResource($payment));

        return ApiResponse::paginated($paginated, meta: [
            'payment_methods' => config('accounting.payment_methods'),
        ]);
    }

    public function store(StorePaymentRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        $payment = $this->accountingService->createPayment($data, $actor);

        return ApiResponse::created(new PaymentResource($payment), 'Payment received.');
    }

    public function refund(RefundPaymentRequest $request, Payment $payment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPayment($payment, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $refund = $this->accountingService->refundPayment($payment, $request->validated(), $actor);

        return ApiResponse::created(new PaymentResource($refund), 'Payment refunded.');
    }

    public function update(UpdatePaymentRequest $request, Payment $payment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPayment($payment, $request->user()), 404);

        if ($request->filled('sync_version') && $request->integer('sync_version') !== $payment->sync_version) {
            return ApiResponse::error(
                message: 'Payment has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new PaymentResource($payment->load(['patient', 'invoice', 'cashbox', 'bankAccount', 'refundedPayment'])))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $payment = $this->accountingService->updatePayment($payment, $request->validated(), $actor);

        return ApiResponse::success(new PaymentResource($payment), 'Payment updated.');
    }

    public function destroy(Request $request, Payment $payment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPayment($payment, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->accountingService->deletePayment($payment, $actor, $request->string('reason')->toString() ?: null);

        return ApiResponse::success(message: 'Payment voided.');
    }
}
