//
//  ClienteView.swift
//  Facturacion
//
//  Created by Arturo Roldan sanchez on 05/08/25.
//

import SwiftUI
// Modelo de Cliente
struct Cliente: Codable, Identifiable, Hashable {
    let id: UUID
    var nombre: String
    var curp: String
    var rfc: String
    var direccion: String
    var correo: String
    var telefono: String
    
    // Hashable se puede implementar automáticamente en este caso
    // Pero lo mostramos explícitamente para mayor claridad
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: Cliente, rhs: Cliente) -> Bool {
        return lhs.id == rhs.id
    }
}

struct ClienteView: View {
    // Campos del formulario
    @State private var nombre = ""
    @State private var curp = ""
    @State private var rfc = ""
    @State private var direccion = ""
    @State private var correo = ""
    @State private var telefono = ""
    //Lista de clientes ya guardados
    @State private var clientes: [Cliente] = []
    // Estados para alerta
    @State private var mostrarAlerta = false
    @State private var mensajeAlerta = ""
    
    var body: some View {
        Form {
            Section(header: Text("Datos del Cliente")) {
                TextField("Nombre", text: $nombre)
                TextField("CURP", text: $curp)
                TextField("RFC", text: $rfc)
                TextField("Direccion", text: $direccion)
                TextField("Correo", text: $correo)
                TextField("Telefono", text: $telefono).keyboardType(.phonePad)
            }
            
            Button("Guardar Cliente"){
                guardarCliente()
            }
            .frame(maxWidth: .infinity, alignment: .center)
            
            if !clientes.isEmpty {
                Section(header: Text("Clientes guardados")) {
                    List(clientes) { cliente in
                        VStack(alignment: .leading) {
                            Text(cliente.nombre)
                                .font(.headline)
                            Text("RFC: \(cliente.rfc)")
                            Text("Tel: \(cliente.telefono)")
                                .foregroundColor(.gray)
                        }
                    }
                }
            }
        }
        .navigationTitle("Agregar Cliente")
        .onAppear(perform: cargarClientes)
        .alert(isPresented: $mostrarAlerta) {
            Alert(title:Text("Mensaje"), message: Text(mensajeAlerta), dismissButton: .default(Text("OK")))
        }
    }
    
    //Funcion para guardar cliente
    private func guardarCliente() {
        guard !nombre.trimmingCharacters(in: .whitespaces).isEmpty else {
            mensajeAlerta = "El nombre cliente es obligatorio."
            mostrarAlerta = true
            return
        }
        
        let nuevoCliente = Cliente(
            id: UUID(),
            nombre: nombre,
            curp: curp,
            rfc: rfc,
            direccion: direccion,
            correo: correo,
            telefono: telefono
        )
        
        clientes.append(nuevoCliente)
        if let data = try? JSONEncoder().encode(clientes) {
            UserDefaults.standard.set(data, forKey: "clientes")
            mensajeAlerta = "Cliente guardado correctamente."
        } else {
            mensajeAlerta = "Error al guardar el cliente."
        }
        
        mostrarAlerta = true
        limpiarFormulario()
        
    }
    //Funcion para cargar clientes desde UserDefaults
    private func cargarClientes() {
        guard let data = UserDefaults.standard.data(forKey: "clientes") else {
            return
        }
        do {
            // Intentamos decodificar los datos como una lista de Cliente
            let decoded = try JSONDecoder().decode([Cliente].self, from: data)
            clientes = decoded
        } catch {
            print("Error al decodificar clientes: \(error.localizedDescription)")
        }
    }
        // Limpiar formulario
        private func limpiarFormulario() {
            nombre = ""
            curp = ""
            rfc = ""
            direccion = ""
            correo = ""
            telefono = ""
        }
    }


#Preview {
    ClienteView()
}
