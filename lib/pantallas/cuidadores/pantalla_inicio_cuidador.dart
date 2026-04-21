import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../../database/database_helper.dart';
import '../paciente/pantalla_inicio_paciente.dart';
import 'pantalla_agregar_paciente.dart';
import '../pantalla_login.dart'; // Asegúrate de que esta ruta sea correcta

class PantallaInicioCuidador extends StatefulWidget {
  final String nombreCuidador;

  const PantallaInicioCuidador({super.key, required this.nombreCuidador});

  @override
  State<PantallaInicioCuidador> createState() => _PantallaInicioCuidadorState();
}

class _PantallaInicioCuidadorState extends State<PantallaInicioCuidador> {
  final DatabaseHelper _db = DatabaseHelper();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>(); // Llave para el menú

  List<Map<String, dynamic>> _familiares = [];
  bool _cargando = true;
  String _fechaFormateada = '';
  String _emailCuidador = ''; // Variable para el correo

  @override
  void initState() {
    super.initState();
    _inicializarFecha();
    _cargarFamiliares();
  }

  Future<void> _inicializarFecha() async {
    await initializeDateFormatting('es_ES', null);
    final DateTime ahora = DateTime.now();
    String fecha = DateFormat("EEEE, d 'de' MMMM", 'es_ES').format(ahora);
    setState(() {
      _fechaFormateada = fecha[0].toUpperCase() + fecha.substring(1);
    });
  }

  Future<void> _cargarFamiliares() async {
    setState(() => _cargando = true);
    final usuarioId = await _db.obtenerSesionActiva();

    if (usuarioId != null) {
      // Cargamos datos del cuidador para el correo
      final datosUsuario = await _db.obtenerUsuarioPorId(usuarioId);

      final listaPacientes = await _db.obtenerPacientesPorCuidador(usuarioId);

      List<Map<String, dynamic>> listaConSalud = [];
      for (var paciente in listaPacientes) {
        final ultimaGlucosa = await _db.obtenerUltimaGlucosa(paciente['id']);

        Map<String, dynamic> datosCompletos = Map.from(paciente);
        datosCompletos['ultima_glucosa'] = ultimaGlucosa?['valor'] ?? 0;
        datosCompletos['ultima_fecha'] = ultimaGlucosa?['fecha'] ?? '';

        listaConSalud.add(datosCompletos);
      }

      setState(() {
        _emailCuidador = datosUsuario?['email'] ?? 'Sin correo';
        _familiares = listaConSalud;
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey, // Asignamos la llave al Scaffold
      backgroundColor: const Color(0xFFF8FAFF),

      // --- MENÚ LATERAL DERECHO (Drawer) ---
      endDrawer: Drawer(
        width: MediaQuery.of(context).size.width * 0.7, // Abarca el 70% del ancho
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 40),
              const CircleAvatar(
                radius: 45,
                backgroundColor: Color(0xFF1C63BB),
                child: Icon(Icons.person, color: Colors.white, size: 50),
              ),
              const SizedBox(height: 20),
              Text(widget.nombreCuidador,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text(_emailCuidador,
                  style: const TextStyle(color: Colors.grey, fontSize: 14)),

              const Spacer(), // Empuja el botón hacia abajo
              const Divider(),

              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text('Cerrar Sesión',
                    style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                onTap: () async {
                  await _db.cerrarSesion();
                  if (!mounted) return;
                  Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const PantallaLogin()),
                          (route) => false
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),

      body: Column(
        children: [
          // ENCABEZADO CON ICONO DE PERFIL
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 60, left: 25, right: 25, bottom: 30),
            decoration: const BoxDecoration(
              color: Color(0xFF1C63BB),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Row( // Row para poner el monito a la derecha
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Bienvenido Cuidador', style: TextStyle(color: Colors.white70, fontSize: 16)),
                    const SizedBox(height: 5),
                    Text(widget.nombreCuidador, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(_fechaFormateada, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                ),

                // ICONO QUE ABRE EL MENÚ
                GestureDetector(
                  onTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.2),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),

          // TITULO "MIS PACIENTES"
          Padding(
            padding: const EdgeInsets.fromLTRB(25, 25, 25, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Mis Pacientes (${_familiares.length})',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
            ),
          ),

          // LISTA DE PACIENTES
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _familiares.isEmpty
                ? const Center(child: Text('No has registrado a ningún paciente aún.', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _familiares.length,
              itemBuilder: (context, index) {
                return _crearTarjetaLista(_familiares[index]);
              },
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final resultado = await Navigator.push(context, MaterialPageRoute(builder: (_) => const PantallaAgregarPaciente()));
          if (resultado == true) _cargarFamiliares();
        },
        backgroundColor: const Color(0xFF00D1FF),
        icon: const Icon(Icons.person_add, color: Colors.black),
        label: const Text('Añadir Paciente', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _crearTarjetaLista(Map<String, dynamic> familiar) {
    final int glucosa = (familiar['ultima_glucosa'] as num).toInt();

    Color bgGlucosa = const Color(0xFFF5F5F5);
    Color textGlucosa = Colors.grey;
    String textoLectura = 'Sin lectura aún';

    if (glucosa > 0) {
      textoLectura = 'Última lectura: $glucosa mg/dL';
      if (glucosa < 70 || glucosa > 180) {
        bgGlucosa = const Color(0xFFFFEBEE);
        textGlucosa = const Color(0xFFD32F2F);
      } else if (glucosa >= 80 && glucosa <= 130) {
        bgGlucosa = const Color(0xFFE8F5E9);
        textGlucosa = const Color(0xFF2E7D32);
      } else {
        bgGlucosa = const Color(0xFFFFF3E0);
        textGlucosa = const Color(0xFFE65100);
      }
    }

    return GestureDetector(
      onTap: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => PantallaInicioPaciente(nombrePaciente: familiar['nombre'], pacienteId: familiar['id'])));
        _cargarFamiliares();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 28,
              backgroundColor: Color(0xFFE8F1FF),
              child: Icon(Icons.person, color: Color(0xFF1C63BB), size: 30),
            ),
            const SizedBox(width: 15),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(familiar['nombre'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
                  const SizedBox(height: 2),
                  Text(familiar['parentesco'], style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: bgGlucosa, borderRadius: BorderRadius.circular(8)),
                    child: Text(textoLectura, style: TextStyle(color: textGlucosa, fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
            ),

            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}