document.addEventListener("DOMContentLoaded", () => {
  const mapElement = document.getElementById("careNestMap");
  if (!mapElement) return;
  const cards = [...document.querySelectorAll(".cn-map-item")];
  const positioned = cards.map(card => ({
    card,
    latitude: Number(card.dataset.latitude),
    longitude: Number(card.dataset.longitude)
  })).filter(item => Number.isFinite(item.latitude) && Number.isFinite(item.longitude) &&
      Math.abs(item.latitude) <= 90 && Math.abs(item.longitude) <= 180 &&
      item.latitude !== 0 && item.longitude !== 0);

  if (!positioned.length || typeof L === "undefined") {
    mapElement.className = "cn-browse-map-empty";
    const message = document.createElement("div");
    const title = document.createElement("strong");
    title.textContent = positioned.length ? "Không tải được bản đồ" : "Chưa có tọa độ trên bản đồ";
    const detail = document.createElement("p");
    detail.textContent = positioned.length
      ? "Bạn vẫn có thể xem danh sách và mở hồ sơ chi tiết."
      : "Các kết quả vẫn được hiển thị đầy đủ ở danh sách bên cạnh.";
    message.append(title, detail);
    mapElement.append(message);
    return;
  }

  const map = L.map(mapElement, { scrollWheelZoom: false });
  L.tileLayer("https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png", {
    maxZoom: 18,
    attribution: "&copy; OpenStreetMap contributors"
  }).addTo(map);
  const bounds = [];
  for (const item of positioned) {
    const point = [item.latitude, item.longitude];
    bounds.push(point);
    const marker = L.circleMarker(point, {
      radius: 10, color: "#0d453d", weight: 2, fillColor: "#176b5b", fillOpacity: .9
    }).addTo(map);
    const popup = document.createElement("div");
    const link = document.createElement("a");
    link.href = item.card.dataset.mapUrl || "#";
    link.textContent = item.card.dataset.mapTitle || "Xem chi tiết";
    link.style.fontWeight = "700";
    const location = document.createElement("p");
    location.textContent = item.card.dataset.mapLocation || "";
    location.style.margin = ".35rem 0 0";
    popup.append(link, location);
    marker.bindPopup(popup);
    item.card.addEventListener("mouseenter", () => marker.openPopup());
  }
  if (bounds.length === 1) map.setView(bounds[0], 12);
  else map.fitBounds(bounds, { padding: [35, 35], maxZoom: 13 });
});
