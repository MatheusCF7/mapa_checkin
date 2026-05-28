import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mapa de Check-in',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const MapaCheckinPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class MapaCheckinPage extends StatefulWidget {
  const MapaCheckinPage({super.key});

  @override
  State<MapaCheckinPage> createState() => _MapaCheckinPageState();
}

class _MapaCheckinPageState extends State<MapaCheckinPage> {
  // Controlador do mapa
  final MapController _mapController = MapController();
  
  // Lista de marcadores (check-ins)
  final List<Marker> _marcadores = [];
  
  // Lista de check-ins para mostrar na lista
  final List<Map<String, dynamic>> _checkins = [];
  
  // Posição atual do usuário
  LatLng? _posicaoAtual;
  
  // Coordenadas da ETEC (exemplo - mude para as da sua escola!)
  static const LatLng _coordenadasETEC = LatLng(-23.5505, -46.6333);
  
  // Status
  String _mensagemStatus = "Verificando localização...";
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _verificarPermissao();
  }

  Future<void> _verificarPermissao() async {
    setState(() {
      _mensagemStatus = "Verificando permissões...";
    });

    // Verificar se o serviço de localização está ativo
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _mensagemStatus = "⚠️ Serviço de localização desativado";
        _carregando = false;
      });
      return;
    }

    // Verificar permissão
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() {
          _mensagemStatus = "❌ Permissão de localização negada";
          _carregando = false;
        });
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _mensagemStatus = "❌ Permissão negada permanentemente";
        _carregando = false;
      });
      return;
    }

    await _obterPosicaoAtual();
  }

  Future<void> _obterPosicaoAtual() async {
    setState(() {
      _mensagemStatus = "Obtendo localização...";
    });

    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      
      setState(() {
        _posicaoAtual = LatLng(position.latitude, position.longitude);
        _carregando = false;
        _mensagemStatus = "✅ Mapa carregado! Toque longo para criar check-in";
      });
      
      // Adicionar marcador da ETEC
      _adicionarMarcadorETEC();
      
      // Centralizar na posição atual
      _mapController.move(_posicaoAtual!, 16);
      
    } catch (e) {
      setState(() {
        _mensagemStatus = "⚠️ Erro ao obter localização";
        _carregando = false;
      });
    }
  }

  void _adicionarMarcadorETEC() {
    setState(() {
      _marcadores.add(
        Marker(
          point: _coordenadasETEC,
          width: 40,
          height: 40,
          child: const Icon(
            Icons.school,
            color: Colors.red,
            size: 40,
          ),
        ),
      );
    });
  }

  void _adicionarMarcadorPosicaoAtual() {
    if (_posicaoAtual == null) return;
    
    setState(() {
      // Remove marcador antigo se existir
      _marcadores.removeWhere((m) => 
        m.child is Icon && (m.child as Icon).color == Colors.blue);
      
      _marcadores.add(
        Marker(
          point: _posicaoAtual!,
          width: 40,
          height: 40,
          child: const Icon(
            Icons.my_location,
            color: Colors.blue,
            size: 40,
          ),
        ),
      );
    });
  }

  void _adicionarCheckIn(LatLng posicao) {
    final novoCheckin = {
      'titulo': 'Check-in #${_checkins.length + 1}',
      'lat': posicao.latitude.toStringAsFixed(4),
      'lng': posicao.longitude.toStringAsFixed(4),
      'hora': '${DateTime.now().hour}:${DateTime.now().minute}',
    };
    
    setState(() {
      _checkins.add(novoCheckin);
      
      // Adiciona marcador visual no mapa
      _marcadores.add(
        Marker(
          point: posicao,
          width: 40,
          height: 40,
          child: const Icon(
            Icons.location_on,
            color: Colors.green,
            size: 40,
          ),
        ),
      );
      
      _mensagemStatus = "📍 Check-in #${_checkins.length} adicionado!";
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("✅ ${novoCheckin['titulo']} criado!")),
    );
  }

  void _centralizarNaETEC() {
    _mapController.move(_coordenadasETEC, 16);
    setState(() {
      _mensagemStatus = "📍 Centralizado na ETEC";
    });
  }

  void _centralizarNaMinhaPosicao() {
    if (_posicaoAtual != null) {
      _mapController.move(_posicaoAtual!, 16);
      _adicionarMarcadorPosicaoAtual();
      setState(() {
        _mensagemStatus = "📍 Centralizado na sua posição";
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Posição atual não disponível")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mapa de Check-in - OpenStreetMap"),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      
      body: Stack(
        children: [
          // Mapa OpenStreetMap
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(-23.5505, -46.6333),
              initialZoom: 13,
              onLongPress: (tapPosition, point) {
                _adicionarCheckIn(point);
              },
            ),
            children: [
              // Camada de tiles (os desenhos do mapa)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.mapa_checkin',
              ),
              
              // Camada de marcadores
              MarkerLayer(
                markers: _marcadores,
              ),
            ],
          ),
          
          // Painel inferior com status
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(blurRadius: 10, color: Colors.black26),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _carregando ? Icons.hourglass_empty : Icons.check_circle,
                        color: _carregando ? Colors.orange : Colors.green,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _mensagemStatus,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "📌 Check-ins: ${_checkins.length}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        "💡 Toque longo no mapa",
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          
          // Lista de check-ins (canto superior direito)
          Positioned(
            top: 16,
            right: 16,
            child: Container(
              width: 200,
              constraints: const BoxConstraints(maxHeight: 200),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(blurRadius: 10, color: Colors.black26),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text(
                      "📋 CHECK-INS",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const Divider(height: 1),
                  if (_checkins.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        "Nenhum",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _checkins.length,
                      itemBuilder: (context, index) {
                        final checkin = _checkins[index];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.location_on, color: Colors.green, size: 16),
                          title: Text(
                            checkin['titulo'],
                            style: const TextStyle(fontSize: 12),
                          ),
                          subtitle: Text(
                            "${checkin['lat']}, ${checkin['lng']}",
                            style: const TextStyle(fontSize: 10),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, size: 16, color: Colors.red),
                            onPressed: () {
                              setState(() {
                                _checkins.removeAt(index);
                                // Remove o marcador do mapa também
                                _marcadores.removeWhere((m) => 
                                  m.child is Icon && (m.child as Icon).color == Colors.green);
                                // Re-adiciona marcadores que não são verdes
                                _marcadores.removeWhere((m) => 
                                  m.child is Icon && (m.child as Icon).color == Colors.green);
                                _adicionarMarcadorETEC();
                                if (_posicaoAtual != null) {
                                  _adicionarMarcadorPosicaoAtual();
                                }
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Check-in removido")),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      
      // Botões flutuantes
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Botão Minha Localização
          FloatingActionButton(
            heroTag: "btn_localizacao",
            onPressed: _centralizarNaMinhaPosicao,
            backgroundColor: Colors.blue,
            child: const Icon(Icons.my_location, color: Colors.white),
          ),
          const SizedBox(height: 12),
          // Botão Escola (ETEC)
          FloatingActionButton(
            heroTag: "btn_escola",
            onPressed: _centralizarNaETEC,
            backgroundColor: Colors.red,
            child: const Icon(Icons.school, color: Colors.white),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}