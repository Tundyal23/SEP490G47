(() => {
    'use strict';

    const root = document.querySelector('[data-address-picker]');
    if (!root) return;

    const city = root.querySelector('[data-address-city]');
    const district = root.querySelector('[data-address-district]');
    const ward = root.querySelector('[data-address-ward]');
    const street = root.querySelector('[data-address-street]');
    const latitude = root.querySelector('[data-address-latitude]');
    const longitude = root.querySelector('[data-address-longitude]');
    const coordinates = root.querySelector('[data-address-coordinates]');
    const summary = root.querySelector('[data-address-summary]');
    const error = root.querySelector('[data-address-error]');
    const mapElement = root.querySelector('[data-address-map]');
    let provinces = [];
    let map = null;
    let marker = null;

    const normalize = value => String(value || '').trim().toLocaleLowerCase('vi')
        .normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/đ/g, 'd');
    const same = (left, right) => normalize(left) === normalize(right);
    const province = () => provinces.find(item => same(item.name, city.value));
    const selectedDistrict = () => (province()?.districts || []).find(item => same(item.name, district.value));
    const optionsFor = input => input === city ? provinces : input === district
        ? province()?.districts || [] : selectedDistrict()?.wards || [];

    function updateSummary() {
        if (summary) summary.textContent = 'Đang chọn: ' +
            ([ward?.value, district.value, city.value].filter(Boolean).join(', ') || 'Chưa chọn');
    }

    function setCoordinates(lat, lng, moveMap = true) {
        if (!latitude || !longitude || !Number.isFinite(Number(lat)) || !Number.isFinite(Number(lng))) return;
        latitude.value = Number(lat).toFixed(6);
        longitude.value = Number(lng).toFixed(6);
        if (coordinates) coordinates.textContent = `${latitude.value}, ${longitude.value}`;
        if (marker && moveMap) {
            marker.setLatLng([Number(lat), Number(lng)]);
            map.setView([Number(lat), Number(lng)], Math.max(map.getZoom(), 12));
        }
    }

    function clearCoordinates() {
        if (latitude) latitude.value = '';
        if (longitude) longitude.value = '';
        if (coordinates) coordinates.textContent = 'Chưa có';
    }

    function useCoordinates(item) {
        if (item?.latitude != null && item?.longitude != null)
            setCoordinates(item.latitude, item.longitude);
        else clearCoordinates();
    }

    function initMap() {
        if (!mapElement || !window.L) return;
        const lat = Number(latitude?.value) || 21.0285;
        const lng = Number(longitude?.value) || 105.8542;
        map = L.map(mapElement).setView([lat, lng], 12);
        L.tileLayer('https://{s}.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png', {
            attribution: '&copy; OpenStreetMap contributors', maxZoom: 19
        }).addTo(map);
        marker = L.marker([lat, lng], { draggable: true }).addTo(map);
        marker.on('dragend', () => {
            const point = marker.getLatLng();
            setCoordinates(point.lat, point.lng, false);
        });
        map.on('click', event => setCoordinates(event.latlng.lat, event.latlng.lng));
    }

    function bind(input) {
        if (!input) return;
        const wrapper = input.closest('[data-address-field]');
        const list = wrapper?.querySelector('[data-address-options]');
        const button = wrapper?.querySelector('[data-address-open]');
        if (!list) return;

        const close = () => { list.hidden = true; };
        const render = () => {
            const query = normalize(input.value);
            const matches = optionsFor(input).filter(item => normalize(item.name).includes(query)).slice(0, 100);
            list.replaceChildren();
            for (const item of matches) {
                const option = document.createElement('button');
                option.type = 'button';
                option.className = 'address-option';
                option.textContent = item.name;
                option.addEventListener('mousedown', event => event.preventDefault());
                option.addEventListener('click', () => {
                    input.value = item.name;
                    if (input === city) { district.value = ''; if (ward) ward.value = ''; }
                    if (input === district && ward) ward.value = '';
                    useCoordinates(item);
                    updateSummary();
                    close();
                });
                list.appendChild(option);
            }
            list.hidden = matches.length === 0;
        };

        input.addEventListener('focus', render);
        input.addEventListener('input', () => {
            if (input === city) { district.value = ''; if (ward) ward.value = ''; }
            if (input === district && ward) ward.value = '';
            clearCoordinates();
            updateSummary();
            render();
        });
        input.addEventListener('blur', () => window.setTimeout(close, 150));
        button?.addEventListener('click', () => {
            input.focus();
            render();
        });
        input.addEventListener('change', () => {
            const selected = optionsFor(input).find(item => same(item.name, input.value));
            if (selected) useCoordinates(selected);
            updateSummary();
        });
    }

    async function geocode() {
        if (!latitude || !city.value.trim()) return;
        const query = [ward?.value, district.value, city.value].filter(Boolean).join(', ');
        if (query.length < 2) return;
        try {
            const response = await fetch(`/Address/Suggest?q=${encodeURIComponent(query)}&limit=1`);
            if (!response.ok) return;
            const items = await response.json();
            if (Array.isArray(items) && items.length) useCoordinates(items[0]);
        } catch { /* The tree remains usable if suggestions are unavailable. */ }
    }

    async function load() {
        try {
            const response = await fetch('/Address/LocationTree');
            if (!response.ok) throw new Error('Không tải được danh sách địa chỉ từ API.');
            const payload = await response.json();
            provinces = Array.isArray(payload) ? payload : payload.data;
            if (!Array.isArray(provinces) || !provinces.length) throw new Error('Danh sách địa chỉ đang trống.');
            error.hidden = true;
        } catch (exception) {
            provinces = [];
            if (error) { error.textContent = exception.message; error.hidden = false; }
        }
    }

    bind(city);
    bind(district);
    bind(ward);
    street?.addEventListener('blur', geocode);
    district.addEventListener('change', geocode);
    ward?.addEventListener('change', geocode);
    updateSummary();
    initMap();
    load();
})();
