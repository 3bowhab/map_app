import 'package:flutter/material.dart' hide Route;
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  LatLng sourceLoaction = LatLng(37.33522879759506, -122.02643932176638);
  LatLng destinationLocation = LatLng(37.33545059040768, -122.03316630195141);
  Set<Marker> markers = {};
  List<PointLatLng> polylineCoordinates = [];
  LocationData? currentLocation;
  GoogleMapController? mapController;
  BitmapDescriptor homeIcon = BitmapDescriptor.defaultMarker;
  BitmapDescriptor destinationIcon = BitmapDescriptor.defaultMarker;
  BitmapDescriptor currentLocationIcon = BitmapDescriptor.defaultMarker;
  BitmapDescriptor serachIcon = BitmapDescriptor.defaultMarker;
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    getPoliPoints();
    getLocation();
    setCustoomMarker();
    super.initState();
  }

  void onMapCreated(GoogleMapController controller) {
    setState(() {
      mapController = controller;
      markers.add(
        Marker(
          markerId: MarkerId('source'),
          position: sourceLoaction,
          infoWindow: InfoWindow(title: 'Source Location'),
          icon: homeIcon,
        ),
      );
      markers.add(
        Marker(
          markerId: MarkerId('destination'),
          position: destinationLocation,
          infoWindow: InfoWindow(title: 'Destination Location'),
          icon: destinationIcon,
        ),
      );
      markers.add(
        Marker(
          markerId: MarkerId('currentLocation'),
          position: LatLng(
            currentLocation!.latitude!,
            currentLocation!.longitude!,
          ),
          infoWindow: InfoWindow(title: 'Current Location'),
          icon: currentLocationIcon,
        ),
      );
    });
  }

  Future<void> getPoliPoints() async {
    // Initialize PolylinePoints
    PolylinePoints polylinePoints = PolylinePoints(
      apiKey: "AIzaSyD9-00g35AzuUaxcU0cyIKUaZLIvbpF8QU",
    );

    // Create Routes API request
    RoutesApiRequest request = RoutesApiRequest(
      origin: PointLatLng(sourceLoaction.latitude, sourceLoaction.longitude),
      destination: PointLatLng(
        destinationLocation.latitude,
        destinationLocation.longitude,
      ),
      travelMode: TravelMode.driving,
      routingPreference: RoutingPreference.trafficAware,
    );

    // Get route using Routes API
    RoutesApiResponse response = await polylinePoints
        .getRouteBetweenCoordinatesV2(request: request);

    if (response.routes.isNotEmpty) {
      Route route = response.routes.first;

      // Access route information
      print('Duration: ${route.durationMinutes} minutes');
      print('Distance: ${route.distanceKm} km');

      // Get polyline points
      setState(() {
        polylineCoordinates = route.polylinePoints ?? [];
      });
    }
  }

  Future<void> getLocation() async {
    Location location = Location();

    location.getLocation().then((location) {
      setState(() {
        currentLocation = location;
      });
    });

    location.onLocationChanged.listen((newLoc) {
      setState(() {
        currentLocation = newLoc;

        markers.removeWhere(
          (marker) => marker.markerId.value == 'currentLocation',
        );

        markers.add(
          Marker(
            markerId: MarkerId('currentLocation'),
            position: LatLng(newLoc.latitude!, newLoc.longitude!),
            infoWindow: InfoWindow(title: 'Current Location'),
            icon: currentLocationIcon,
          ),
        );
      });
    });
  }

  Future<void> setCustoomMarker() async {
    homeIcon = await BitmapDescriptor.asset(
      ImageConfiguration(size: Size(48, 48)),
      'assets/home.png',
    );
    destinationIcon = await BitmapDescriptor.asset(
      ImageConfiguration(size: Size(48, 48)),
      'assets/offices.png',
    );
    currentLocationIcon = await BitmapDescriptor.asset(
      ImageConfiguration(size: Size(48, 48)),
      'assets/user.png',
    );
    serachIcon = await BitmapDescriptor.asset(
      ImageConfiguration(size: Size(48, 48)),
      'assets/unknown.png',
    );
  }

  Future<void> searchDestination(String address) async {
    try {
      List<geocoding.Location> locations = await geocoding.locationFromAddress(
        address,
      );

      if (locations.isNotEmpty) {
        var firstLocation = locations.first;
        var newLatlng = LatLng(firstLocation.latitude, firstLocation.longitude);

        setState(() {
          // markers.removeWhere((m) => m.markerId.value == 'search');
          // markers.add(
          //   Marker(
          //     markerId: const MarkerId('search'),
          //     position: newLatlng,
          //     infoWindow: InfoWindow(title: 'search: $address'),
          //     icon: serachIcon,
          //   ),
          // );

          destinationLocation = newLatlng;
          markers.removeWhere((m) => m.markerId.value == 'destination');
          markers.add(
            Marker(
              markerId: const MarkerId('destination'),
              position: newLatlng,
              infoWindow: InfoWindow(title: 'Destination: $address'),
              icon: destinationIcon,
            ),
          );
        });

        mapController?.animateCamera(CameraUpdate.newLatLngZoom(newLatlng, 16));

        getPoliPoints();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Can't find the location: $address")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: currentLocation == null
          ? Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                GoogleMap(
                  mapType: MapType.normal,
                  myLocationButtonEnabled: true,
                  initialCameraPosition: CameraPosition(
                    target: sourceLoaction,
                    zoom: 16,
                  ),
                  markers: markers,
                  onMapCreated: onMapCreated,
                  polylines: {
                    Polyline(
                      polylineId: PolylineId('route'),
                      points: polylineCoordinates
                          .map(
                            (point) => LatLng(point.latitude, point.longitude),
                          )
                          .toList(),
                      color: Colors.blue,
                      width: 5,
                    ),
                  },

                  // myLocationEnabled: true,

                  // polygons: {
                  //   Polygon(
                  //     polygonId: PolygonId('area'),
                  //     points: [
                  //       sourceLoaction,
                  //       destinationLocation,
                  //       LatLng(37.3300, -122.0400),
                  //     ],
                  //     fillColor: Colors.green.withValues(alpha: 0.5),
                  //     strokeColor: Colors.green,
                  //     strokeWidth: 2,
                  //   ),
                  // },

                  // onTap: (argument) {
                  //   setState(() {
                  //     markers.add(
                  //       Marker(
                  //         // markerId: MarkerId(argument.toString()), /// multiple marker
                  //         markerId: MarkerId('Tapped Location'), //         /// single marker
                  //         position: argument,
                  //         infoWindow: InfoWindow(title: 'Tapped Location'),
                  //       ),
                  //     );
                  //   });
                  // },
                ),
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        controller: searchController,
                        decoration: InputDecoration(
                          hintText: "Search for a location",
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.search),
                            onPressed: () =>
                                searchDestination(searchController.text),
                          ),
                          border: InputBorder.none,
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        onSubmitted: (value) => searchDestination(value),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
