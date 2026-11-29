import { redirect } from 'next/navigation';
import { getAdminContext } from '@/lib/admin';
import { formatMinor } from '@/lib/money';
import { isOrderStatus, type OrderStatus } from '@/lib/orders';
import AdminBlocked from '@/components/admin/AdminBlocked';
import AdminHeader from '@/components/admin/AdminHeader';

export const dynamic = 'force-dynamic';

const HISTORY_DAYS = 7;
const MAX_ORDERS = 1000;

interface HistoryOrder {
  id: string;
  status: string;
  currency: string;
  total_minor: number;
  guest_note: string | null;
  created_at: string;
  locations: { label: string } | null;
  order_items: { id: string; name_snapshot: string; qty: number }[];
}

const STATUS_LABELS: Record<OrderStatus, string> = {
  received: 'New',
  preparing: 'Preparing',
  ready: 'Ready',
  delivered: 'Delivered',
  cancelled: 'Cancelled',
};

const STATUS_CLASSES: Record<OrderStatus, string> = {
  received: 'bg-warn-soft text-warn',
  preparing: 'bg-warn-soft text-warn',
  ready: 'bg-accent-soft text-accent-strong',
  delivered: 'bg-fill text-muted',
  cancelled: 'bg-danger-soft text-danger',
};

/** Past orders, newest first, grouped by the venue's local day. */
export default async function AdminOrdersPage() {
  const admin = await getAdminContext();
  if (admin.status === 'signed-out') redirect('/login?returnTo=/admin/orders');
  if (admin.status !== 'ok') return <AdminBlocked context={admin} />;

  const since = new Date(Date.now() - HISTORY_DAYS * 24 * 60 * 60 * 1000).toISOString();
  const [{ data: venueRow, error: venueError }, { data, error }] = await Promise.all([
    admin.supabase.from('venues').select('timezone').eq('id', admin.venue.id).maybeSingle(),
    admin.supabase
      .from('orders')
      .select('id, status, currency, total_minor, guest_note, created_at, locations(label), order_items(id, name_snapshot, qty)')
      .eq('venue_id', admin.venue.id)
      .gte('created_at', since)
      .order('created_at', { ascending: false })
      .limit(MAX_ORDERS),
  ]);

  if (venueError) console.error('Failed to load venue timezone:', venueError);
  if (error) {
    console.error('Failed to load order history:', error);
    throw new Error('Order history failed to load');
  }

  const timeZone = (venueRow?.timezone as string | undefined) ?? 'Africa/Dar_es_Salaam';
  const orders = (data as unknown as HistoryOrder[]) ?? [];
  const dayKey = new Intl.DateTimeFormat('en-CA', { timeZone, year: 'numeric', month: '2-digit', day: '2-digit' });
  const dayLabel = new Intl.DateTimeFormat('en-NZ', { timeZone, weekday: 'long', day: 'numeric', month: 'long' });
  const timeLabel = new Intl.DateTimeFormat('en-NZ', { timeZone, hour: 'numeric', minute: '2-digit' });

  const days: { key: string; label: string; orders: HistoryOrder[]; totalMinor: number }[] = [];
  for (const order of orders) {
    const at = new Date(order.created_at);
    const key = dayKey.format(at);
    let day = days.at(-1);
    if (!day || day.key !== key) {
      day = { key, label: dayLabel.format(at), orders: [], totalMinor: 0 };
      days.push(day);
    }
    day.orders.push(order);
    if (order.status !== 'cancelled') day.totalMinor += order.total_minor;
  }

  return (
    <>
      <AdminHeader venueName={admin.venue.name} />
      <main className="mx-auto max-w-3xl px-4 pt-6 pb-16">
        <h1 className="text-2xl font-semibold">Order history</h1>
        <p className="mt-1 text-sm text-muted">The last {HISTORY_DAYS} days.</p>

        {days.length === 0 && <p className="mt-8 text-muted">No orders yet.</p>}

        {days.map((day) => (
          <section key={day.key} className="mt-8">
            <div className="flex items-baseline justify-between gap-4 border-b border-line pb-2">
              <h2 className="font-semibold">{day.label}</h2>
              <p className="text-sm text-muted">
                {day.orders.length} {day.orders.length === 1 ? 'order' : 'orders'} ·{' '}
                {formatMinor(day.totalMinor, admin.venue.currency)}
              </p>
            </div>
            <ul className="divide-y divide-line">
              {day.orders.map((order) => {
                const status = isOrderStatus(order.status) ? order.status : null;
                return (
                  <li key={order.id} className="flex items-start gap-3 py-3">
                    <p className="w-16 shrink-0 text-sm text-muted tabular-nums">{timeLabel.format(new Date(order.created_at))}</p>
                    <div className="min-w-0 flex-1">
                      <p className="font-medium">{order.locations?.label ?? 'Unknown table'}</p>
                      <p className="text-sm text-muted">
                        {order.order_items.map((item) => `${item.qty}× ${item.name_snapshot}`).join(', ')}
                      </p>
                      {order.guest_note && <p className="mt-1 text-sm italic text-muted">“{order.guest_note}”</p>}
                    </div>
                    <div className="shrink-0 text-right">
                      <p className={`text-sm tabular-nums ${status === 'cancelled' ? 'text-muted line-through' : ''}`}>
                        {formatMinor(order.total_minor, order.currency)}
                      </p>
                      {status && (
                        <span className={`mt-1 inline-block rounded-full px-2 py-0.5 text-xs font-medium ${STATUS_CLASSES[status]}`}>
                          {STATUS_LABELS[status]}
                        </span>
                      )}
                    </div>
                  </li>
                );
              })}
            </ul>
          </section>
        ))}
      </main>
    </>
  );
}
