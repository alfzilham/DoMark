/** Placeholder rows shown while a list is being fetched. Script-made, so never stuck without it. */
export function skeletonRows(count: number): HTMLLIElement[] {
  return Array.from({ length: count }, () => {
    const row = document.createElement('li');
    row.className = 'skeleton-row';
    row.setAttribute('aria-hidden', 'true');
    for (let i = 0; i < 3; i++) row.append(Object.assign(document.createElement('span'), { className: 'skeleton' }));
    return row;
  });
}
