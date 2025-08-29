//
//  ProductoView.swift
//  Facturacion
//
//  Created by Arturo Roldan sanchez on 05/08/25.
//

import SwiftUI

// Modelo de Producto
struct Producto: Codable, Identifiable {
    var id: UUID
    var nombre: String
    var precio: Double
}
// Vista del Producto
struct ProductoView: View {
    //Campos de formulario
    @State private var nombre = ""
    @State private var precioTexto = ""
    //Lista de productos ya guwardados
    @State private var productos: [Producto] = []
    
    //Estados de alerta
    @State private var mostrarAlerta = false
    @State private var mensajeAlerta = ""
    
    var body: some View {
        Form {
            Section(header: Text("Datos del Producto")) {
                TextField("Nombre", text: $nombre)
                TextField("Precio", text: $precioTexto)
                    .keyboardType(.decimalPad)
            }
            
            Button("Guardar Producto") {
                guardarProducto()
            }
            .frame(maxWidth: .infinity, alignment: .center)
            if !productos.isEmpty {
                Section(header: Text("Productos guardados")) {
                    List(productos) { producto in
                        VStack(alignment: .leading) {
                            Text(producto.nombre)
                                .font(.headline)
                            Text("Precio: $\(producto.precio, specifier: "%.2f")")
                                .foregroundColor(.gray)
                        }
                    }
                }
            }
        }
        .navigationTitle("Agregar Productos")
        .onAppear(perform: cargarProductos)
        .alert(isPresented: $mostrarAlerta) {
            Alert(title: Text("Mensaje"), message: Text(mensajeAlerta), dismissButton: .default(Text("OK")))
        }
    }
    
    //Guardar producto
    private func guardarProducto() {
        guard !nombre.trimmingCharacters(in: .whitespaces).isEmpty else {
            mensajeAlerta = "El nombre del producto es obligatorio."
            mostrarAlerta = true
            return
        }
        guard let precio = Double(precioTexto.replacingOccurrences(of: ",", with: ".")) else {
            mensajeAlerta = "El precio no es valido"
            mostrarAlerta = true
            return
        }
        
        let nuevoProducto = Producto(id: UUID(), nombre: nombre, precio: precio)
        productos.append(nuevoProducto)
        
        if let data = try? JSONEncoder().encode(productos) {
            UserDefaults.standard.set(data, forKey: "productos")
            mensajeAlerta = "Producto guardado correctamente."
        } else {
            mensajeAlerta = "Error al guardar el producto."
        }
        mostrarAlerta = true
        limpiarFormulario()
    }
    private func cargarProductos() {
        guard let data = UserDefaults.standard.data(forKey: "productos") else { return }
        do {
            let decoded = try JSONDecoder().decode([Producto].self, from: data)
            productos = decoded
        } catch {
            print("Error al decodificar productos \(error.localizedDescription)")
        }
    }
    //Limpiar formulario
    private func limpiarFormulario() {
        nombre = ""
        precioTexto = ""
    }
}

#Preview {
    ProductoView()
}
