// Initialize the map
const map = L.map('leaflet-map', {
    scrollWheelZoom: false  // Disabled by default
}).setView(
    // Center on event if on event page
    events.length === 1 ?
        [events[0].latitude, events[0].longitude] :
        [34.503333, -82.641667],
    7);

const prefersDark = window.matchMedia('(prefers-color-scheme: dark)').matches;
const tileUrl = prefersDark ?
    'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png' :
    'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const tileAttribution = prefersDark ?
    '&copy; <a href="http://www.openstreetmap.org/copyright">OpenStreetMap</a> &copy; <a href="https://carto.com/attributions">CARTO</a>' :
    '&copy; <a href="http://www.openstreetmap.org/copyright">OpenStreetMap</a>';

L.tileLayer(tileUrl, {
    maxZoom: 19,
    attribution: tileAttribution
}).addTo(map);

// Enable scroll zoom when user clicks the map
map.on('click', function () {
    map.scrollWheelZoom.enable();
});

// Disable scroll zoom when mouse leaves the map
map.on('mouseout', function () {
    map.scrollWheelZoom.disable();
});
const battleIcon = L.icon({
    iconUrl: '/assets/images/markers/battle-marker.svg',
    iconSize: [50, 50],
    iconAnchor: [25, 25],
    popupAnchor: [0, -20],
});

const monumentIcon = L.icon({
    iconUrl: '/assets/images/markers/monument-marker.svg',
    iconSize: [50, 50],
    iconAnchor: [25, 50],
    popupAnchor: [0, -45],
});

const generalIcon = L.icon({
    iconUrl: '/assets/images/markers/general-marker.svg',
    iconSize: [50, 50],
    iconAnchor: [25, 50],
    popupAnchor: [0, -45],
});

const dateFormat = {
    month: 'long',
    day: 'numeric',
    year: 'numeric'
}

// Mirrors the Ruby/Liquid slug generation used for the actual event page path
// (_config.yml's name_expr + the slugify filter in _plugins/filters.rb).
function eventSlug(name) {
    return name
        .replace("'", "-")
        .toLowerCase()
        .trim()
        .replace(/[^\w\s-]/g, '')
        .replace(/[\s_-]+/g, '-')
        .replace(/^-+|-+$/g, '');
}

for (let i = 0; i < events.length; i++) {
    const event = events[i];

    if (!event.latitude || !event.longitude)
        continue;

    const marker = L.marker([event.latitude, event.longitude], { icon: event.battle ? battleIcon : generalIcon }).addTo(map);
    marker.bindPopup(`
        <b class="fs-6"><a href="/events/${eventSlug(event.name)}">${event.name}</a></b>
        <p>
        ${new Date(event.start).toLocaleDateString('en-US', dateFormat)} to ${new Date(event.end).toLocaleDateString('en-US', dateFormat)}
        </p>
        <p>
        ${event.description}
        </p>
        
        <a href="https://www.google.com/maps/place/${event.latitude},${event.longitude}" target="_blank" class="btn btn-sm btn-primary border" role="button"><i class="fa-solid fa-compass"></i> Directions</a>
    `);

    if (!hideArrows && i < events.length - 1) {
        const nextEvent = events[i + 1];
        const latlngs = [
            [event.latitude, event.longitude],
            [nextEvent.latitude, nextEvent.longitude]
        ];
        const polyline = L.polyline(latlngs, { color: prefersDark ? 'white' : 'black', weight: 2, }).addTo(map);
        //polyline.arrowheads({ size: '20px', frequency: 'endonly', fill: true });
    }
}
for (const monument of monuments)
    L.marker([monument.latitude, monument.longitude], { icon: monumentIcon }).bindPopup(`
        <b class="fs-6">${monument.name}</b>
        <p>
        ${monument.description}
        </p>
        <p><em>Source: <a href="${monument.link}" target="_blank">${monument.source}</a></em></p>
        <a href="https://www.google.com/maps/place/${monument.latitude},${monument.longitude}" target="_blank" class="btn btn-sm btn-primary border" role="button"><i class="fa-solid fa-compass"></i> Directions</a>

    `).addTo(map);

