/** Shown instantly while order history loads. */
export default function AdminOrdersLoading() {
  return (
    <div role="status" aria-label="Loading order history">
      <div className="h-14 border-b border-line bg-surface" />
      <div className="mx-auto max-w-3xl animate-pulse px-4 pt-6">
        <div className="h-8 w-40 rounded-md bg-fill" />
        {[0, 1, 2, 3, 4, 5].map((row) => (
          <div key={row} className="mt-5 h-14 rounded-xl bg-fill" />
        ))}
      </div>
    </div>
  );
}
