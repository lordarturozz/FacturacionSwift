//
//  FacturaViewModel.swift
//  Facturacion
//
//  Created by Arturo Roldan sanchez on 07/08/25.
//
import Foundation

class FacturaViewModel: ObservableObject {
    @Published var facturas: [Factura] = []

    init() {
        cargarFacturas()
    }

    func cargarFacturas() {
        if let data = UserDefaults.standard.data(forKey: "facturas"),
           let facturasGuardadas = try? JSONDecoder().decode([Factura].self, from: data) {
            facturas = facturasGuardadas
        }
    }
}

