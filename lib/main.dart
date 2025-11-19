import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'dart:async';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Peta & Lokasi Saya',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
      ),
      home: const MapScreen(),
    );
  }
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  // Controller untuk Google Maps
  final Completer<GoogleMapController> _controller = Completer<GoogleMapController>();

  // Set Marker
  final Set<Marker> _markers = {};

  // State variables (Sama seperti kode referensi "sukses" Anda)
  bool isLoading = false;
  String? errorMessage;
  String? kecamatan;
  String? kota;

  // Lokasi default (Monas, Jakarta) agar peta tidak blank saat awal
  static const LatLng _defaultCenter = LatLng(-6.175392, 106.827153);

  @override
  void initState() {
    super.initState();
    _addMarker(_defaultCenter, 'Jakarta', 'Lokasi Default');
  }

  // Fungsi helper untuk update marker di peta
  void _addMarker(LatLng position, String title, String snippet) {
    setState(() {
      _markers.clear(); // Hapus marker lama agar hanya ada 1 pin
      _markers.add(
        Marker(
          markerId: const MarkerId('current_location'),
          position: position,
          infoWindow: InfoWindow(title: title, snippet: snippet),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
      );
    });
  }

  // --- FUNGSI UTAMA: LOGIKA DIGABUNGKAN ---
  // Menggunakan logika permission yang kuat dari kode referensi Anda,
  // ditambah logika update kamera peta.
  Future<void> _getLocation() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
      kecamatan = null;
      kota = null;
    });

    try {
      // 1. Cek Layanan GPS (Logika dari kode sukses)
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Layanan lokasi tidak aktif. Mohon aktifkan GPS.');
      }

      // 2. Cek Izin Lokasi (Logika dari kode sukses)
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Izin lokasi ditolak oleh pengguna.');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
            'Izin lokasi ditolak permanen. Silakan ubah di pengaturan aplikasi.');
      }

      // 3. Ambil Posisi (Logika dari kode sukses)
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // 4. Reverse Geocoding (Ambil Alamat)
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        LatLng currentLocation = LatLng(position.latitude, position.longitude);

        // --- BAGIAN PETA (Fitur Tambahan Code A) ---
        // Arahkan kamera Google Maps ke lokasi baru
        final GoogleMapController mapController = await _controller.future;
        await mapController.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: currentLocation, zoom: 17.0),
          ),
        );

        // Tambahkan Marker di posisi baru
        _addMarker(
          currentLocation,
          place.street ?? 'Lokasi Saya',
          '${place.subLocality}, ${place.subAdministrativeArea}',
        );
        // -------------------------------------------

        // Update UI Text (Sesuai kode sukses)
        setState(() {
          kecamatan = place.subLocality;
          kota = place.subAdministrativeArea;
        });
      } else {
        throw Exception('Tidak dapat menemukan informasi alamat.');
      }
    } catch (e) {
      setState(() {
        errorMessage = e.toString().replaceAll("Exception: ", "");
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Peta & Lokasi Saya',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF1A237E),
      ),
      body: Column(
        children: [
          // AREA PETA (2/3 Layar)
          Expanded(
            flex: 2,
            child: GoogleMap(
              onMapCreated: (GoogleMapController controller) {
                if (!_controller.isCompleted) {
                  _controller.complete(controller);
                }
              },
              initialCameraPosition: const CameraPosition(
                target: _defaultCenter,
                zoom: 11.0,
              ),
              markers: _markers,
              mapType: MapType.normal,
              myLocationEnabled: true, // Menampilkan titik biru bawaan Google
              myLocationButtonEnabled: false, // Kita pakai tombol custom di bawah
              zoomControlsEnabled: true,
            ),
          ),

          // AREA INFORMASI & TOMBOL (1/3 Layar)
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Card Informasi
                  Expanded(
                    child: Card(
                      elevation: 4.0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Center(
                          child: isLoading
                              ? const CircularProgressIndicator()
                              : (errorMessage != null)
                                  ? Text(
                                      errorMessage!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(color: Colors.red),
                                    )
                                  : (kecamatan == null && kota == null)
                                      ? const Text(
                                          'Tekan tombol untuk mencari lokasi Anda.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(color: Colors.grey),
                                        )
                                      : Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              "Lokasi Ditemukan:",
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'Kecamatan: $kecamatan',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Text(
                                              'Kota: $kota',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Tombol Aksi
                  ElevatedButton.icon(
                    onPressed: isLoading ? null : _getLocation,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A237E),
                      padding: const EdgeInsets.symmetric(vertical: 16.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                    icon: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location, color: Colors.white),
                    label: Text(
                      isLoading ? 'Mencari Lokasi...' : 'TAMPILKAN LOKASI SAAT INI',
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}