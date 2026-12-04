// Same hand-relative geometry as tools/gesture_geometry.py.
export function fingerCount(p) {
  if (!p || p.length !== 21) return -1;
  let ax = p[9].x - p[0].x, ay = p[9].y - p[0].y;
  const palm = Math.hypot(ax, ay);
  if (palm < 1e-5) return -1;
  ax /= palm; ay /= palm;
  const distance = (a, b) => Math.hypot(p[a].x-p[b].x, p[a].y-p[b].y);
  let count = 0;
  for (const [tip,pip,mcp] of [[8,6,5],[12,10,9],[16,14,13],[20,18,17]]) {
    const projection = (p[tip].x-p[pip].x)*ax + (p[tip].y-p[pip].y)*ay;
    if (projection > palm*.12 && distance(tip,0)>distance(pip,0)+palm*.08 && distance(tip,mcp)>distance(pip,mcp)+palm*.12) count++;
  }
  if (count===4 && distance(4,17)>distance(3,17)+palm*.12 && distance(4,5)>palm*.48) count=5;
  return count;
}
