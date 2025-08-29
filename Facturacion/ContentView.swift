//
//  ContentView.swift
//  Facturacion
//
//  Created by Arturo Roldan sanchez on 05/08/25.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationView {
            List {
                // Cada uno lleva a un frame diferente
                NavigationLink("Registrar Empresa", destination: EmpresaView())
                NavigationLink("Registrar Cliente", destination: ClienteView())
                NavigationLink("Registrar Producto", destination: ProductoView())
                NavigationLink("Nueva Factura", destination: FacturaView())
                NavigationLink("Historial de Facturas", destination: HistorialView())
                
            }
            .navigationTitle(Text("Sistema de Facturacion")).padding(20)
        }
    }
}

#Preview {
    ContentView()
}
