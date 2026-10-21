document.addEventListener("DOMContentLoaded", () => {
  document.querySelectorAll("input[data-report-preview]").forEach((input) => {
    const preview = document.getElementById(input.dataset.reportPreview);
    if (!preview) return;
    let urls = [];
    input.addEventListener("change", () => {
      urls.forEach((url) => URL.revokeObjectURL(url));
      urls = [];
      preview.replaceChildren();
      const files = Array.from(input.files || []);
      const imageCount = files.filter((file) => file.type.startsWith("image/")).length;
      const videoCount = files.filter((file) => file.type.startsWith("video/")).length;
      const totalBytes = files.reduce((sum, file) => sum + file.size, 0);
      if (imageCount > 5 || videoCount > 1 || totalBytes > 50 * 1024 * 1024) {
        input.setCustomValidity("Tối đa 5 ảnh, 1 video và 50 MB cho mỗi báo cáo.");
        input.reportValidity();
      } else input.setCustomValidity("");
      files.forEach((file) => {
        const item = document.createElement("div");
        item.className = "cn-chip";
        const url = URL.createObjectURL(file);
        urls.push(url);
        const media = document.createElement(file.type.startsWith("video/") ? "video" : "img");
        media.src = url;
        media.style.maxWidth = "120px";
        media.style.maxHeight = "90px";
        if (media.tagName === "VIDEO") media.controls = true;
        media.alt = file.name;
        item.append(media, document.createTextNode(` ${file.name}`));
        preview.append(item);
      });
    });
  });

  const sidebar = document.getElementById("moderatorSidebar");
  const sidebarToggle = document.querySelector(".cn-mod-menu-toggle");
  if (sidebar && sidebarToggle) {
    sidebarToggle.addEventListener("click", () => {
      const open = sidebar.classList.toggle("is-open");
      sidebarToggle.setAttribute("aria-expanded", String(open));
    });
    document.addEventListener("click", (event) => {
      if (!sidebar.contains(event.target) && !sidebarToggle.contains(event.target)) {
        sidebar.classList.remove("is-open");
        sidebarToggle.setAttribute("aria-expanded", "false");
      }
    });
  }

  const accountMenu = document.querySelector(".cn-user-menu");
  if (accountMenu) {
    document.addEventListener("click", (event) => {
      if (!accountMenu.contains(event.target)) accountMenu.open = false;
    });
    document.addEventListener("keydown", (event) => {
      if (event.key === "Escape") accountMenu.open = false;
    });
  }
});
