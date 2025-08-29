////  FacturaView.swift
//  Facturacion
//
//  Created by Arturo Roldan sanchez on 05/08/25.
//

import SwiftUI

struct FacturaView: View {
    // Datos de empresa (cargados directamente como en EmpresaView)
    @State private var nombreEmpresa = UserDefaults.standard.string(forKey: "empresa_nombre") ?? ""
    @State private var rfcEmpresa = UserDefaults.standard.string(forKey: "empresa_rfc") ?? ""
    @State private var direccionEmpresa = UserDefaults.standard.string(forKey: "empresa_direccion") ?? ""
    @State private var logoEmpresaData = UserDefaults.standard.data(forKey: "empresa_logo")
    
    // Datos de clientes (igual que en ClienteView)
    @State private var clientes: [Cliente] = []
    
    // Datos de productos (igual que en ProductoView)
    @State private var productos: [Producto] = []
    
    // Estados para la factura
    @State private var clienteSeleccionado: Cliente?
    @State private var productosSeleccionados: [(producto: Producto, cantidad: Int)] = []
    @State private var folioFactura = 1
    @State private var fechaFactura = Date()
    @State private var metodoPago = "PUE"
    @State private var formaPago = "01"
    @State private var usoCFDI = "G03"
    @State private var mostrarAlerta = false
    @State private var mensajeAlerta = ""
    
    var body: some View {
        Form {
            Section(header: Text("Datos de la Empresa")) {
                if !nombreEmpresa.isEmpty {
                    Text(nombreEmpresa)
                    Text("RFC: \(rfcEmpresa)")
                    Text(direccionEmpresa)
                    
                    if let logoData = logoEmpresaData, let uiImage = UIImage(data: logoData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 60)
                    }
                } else {
                    Text("No hay datos de empresa configurados")
                        .foregroundColor(.red)
                }
            }
            
            Section(header: Text("Datos de Factura")) {
                Text("Folio: \(folioFactura)")
                DatePicker("Fecha", selection: $fechaFactura, displayedComponents: .date)
                
                Picker("Método de Pago", selection: $metodoPago) {
                    Text("PUE - Pago en una sola exhibición").tag("PUE")
                    Text("PPD - Pago en parcialidades").tag("PPD")
                }
                
                Picker("Forma de Pago", selection: $formaPago) {
                    Text("01 - Efectivo").tag("01")
                    Text("04 - Tarjeta de Crédito").tag("04")
                    Text("28 - Tarjeta de Débito").tag("28")
                }
                
                Picker("Uso CFDI", selection: $usoCFDI) {
                    Text("G03 - Gastos en general").tag("G03")
                    Text("P01 - Por definir").tag("P01")
                }
            }
            
            Section(header: Text("Seleccionar Cliente")) {
                Picker("Cliente", selection: $clienteSeleccionado) {
                    Text("Seleccione un cliente").tag(Optional<Cliente>.none)
                    ForEach(clientes, id: \.id) { cliente in
                        Text(cliente.nombre).tag(Optional(cliente))
                    }
                }
                .pickerStyle(MenuPickerStyle())
                
                if let cliente = clienteSeleccionado {
                    VStack(alignment: .leading) {
                        Text("RFC: \(cliente.rfc)")
                        Text("Dirección: \(cliente.direccion)")
                        Text("Teléfono: \(cliente.telefono)")
                    }
                    .font(.caption)
                }
            }
            
            Section(header: Text("Productos Disponibles")) {
                ForEach(productos) { producto in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(producto.nombre)
                                .font(.headline)
                            Text("$\(producto.precio, specifier: "%.2f")")
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Stepper(value: Binding(
                            get: { self.cantidadParaProducto(producto) },
                            set: { self.actualizarCantidad($0, para: producto) }
                        ), in: 0...100) {
                            Text("\(self.cantidadParaProducto(producto))")
                        }
                        .frame(width: 120)
                    }
                }
            }
            
            if !productosSeleccionados.isEmpty {
                Section(header: Text("Productos Seleccionados")) {
                    ForEach(productosSeleccionados.indices, id: \.self) { index in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(productosSeleccionados[index].producto.nombre)
                                Text("Cantidad: \(productosSeleccionados[index].cantidad)")
                                    .font(.caption)
                            }
                            Spacer()
                            Text("$\(productosSeleccionados[index].producto.precio * Double(productosSeleccionados[index].cantidad), specifier: "%.2f")")
                            Button(action: {
                                productosSeleccionados.remove(at: index)
                            }) {
                                Image(systemName: "trash")
                                    .foregroundColor(.red)
                            }
                        }
                    }
                }
                
                Section(header: Text("Totales")) {
                    let subtotal = calcularSubtotal()
                    let iva = calcularIVA(subtotal: subtotal)
                    let total = subtotal + iva
                    
                    HStack {
                        Text("Subtotal:")
                        Spacer()
                        Text("$\(subtotal, specifier: "%.2f")")
                    }
                    
                    HStack {
                        Text("IVA (16%):")
                        Spacer()
                        Text("$\(iva, specifier: "%.2f")")
                    }
                    
                    HStack {
                        Text("Total:")
                            .bold()
                        Spacer()
                        Text("$\(total, specifier: "%.2f")")
                            .bold()
                    }
                }
                
                Section {
                    Button(action: generarFactura) {
                        HStack {
                            Spacer()
                            Text("Generar Factura CFDI/XML")
                                .bold()
                            Spacer()
                        }
                    }
                    .disabled(clienteSeleccionado == nil)
                }
            }
        }
        .navigationTitle("Nueva Factura")
        .alert("Aviso", isPresented: $mostrarAlerta) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(mensajeAlerta)
        }
        .onAppear {
            cargarClientes()
            cargarProductos()
            cargarUltimoFolio()
        }
    }
    
    private func cargarClientes() {
        guard let data = UserDefaults.standard.data(forKey: "clientes") else {
            mensajeAlerta = "No hay clientes registrados"
            mostrarAlerta = true
            return
        }
        
        do {
            clientes = try JSONDecoder().decode([Cliente].self, from: data)
        } catch {
            mensajeAlerta = "Error al cargar clientes: \(error.localizedDescription)"
            mostrarAlerta = true
        }
    }
    
    private func cargarProductos() {
        guard let data = UserDefaults.standard.data(forKey: "productos") else {
            mensajeAlerta = "No hay productos registrados"
            mostrarAlerta = true
            return
        }
        
        do {
            productos = try JSONDecoder().decode([Producto].self, from: data)
        } catch {
            mensajeAlerta = "Error al cargar productos: \(error.localizedDescription)"
            mostrarAlerta = true
        }
    }
    
    private func cantidadParaProducto(_ producto: Producto) -> Int {
        productosSeleccionados.first { $0.producto.id == producto.id }?.cantidad ?? 0
    }
    
    private func actualizarCantidad(_ cantidad: Int, para producto: Producto) {
        if cantidad == 0 {
            productosSeleccionados.removeAll { $0.producto.id == producto.id }
        } else {
            if let index = productosSeleccionados.firstIndex(where: { $0.producto.id == producto.id }) {
                productosSeleccionados[index].cantidad = cantidad
            } else {
                productosSeleccionados.append((producto: producto, cantidad: cantidad))
            }
        }
    }
    
    private func calcularSubtotal() -> Double {
        productosSeleccionados.reduce(0) {
            $0 + ($1.producto.precio * Double($1.cantidad))
        }
    }
    
    private func calcularIVA(subtotal: Double) -> Double {
        subtotal * 0.16
    }
    
    private func cargarUltimoFolio() {
        folioFactura = UserDefaults.standard.integer(forKey: "ultimoFolio") + 1
    }
    
    private func generarFactura() {
        guard !nombreEmpresa.isEmpty else {
            mensajeAlerta = "No se han configurado los datos de la empresa"
            mostrarAlerta = true
            return
        }
        
        guard let cliente = clienteSeleccionado else {
            mensajeAlerta = "Debe seleccionar un cliente"
            mostrarAlerta = true
            return
        }
        
        guard !productosSeleccionados.isEmpty else {
            mensajeAlerta = "Debe agregar al menos un producto"
            mostrarAlerta = true
            return
        }
        
        let subtotal = calcularSubtotal()
        let iva = calcularIVA(subtotal: subtotal)
        let total = subtotal + iva
        
        let empresa = Empresa(
            nombre: UserDefaults.standard.string(forKey: "empresa_nombre") ?? "",
            rfc: UserDefaults.standard.string(forKey: "empresa_rfc") ?? "",
            direccion: UserDefaults.standard.string(forKey: "empresa_direccion") ?? ""
        )
        let factura = Factura(
            folio: folioFactura,
            fecha: fechaFactura,
            empresa: Empresa(nombre: nombreEmpresa, rfc: rfcEmpresa, direccion: direccionEmpresa),
            cliente: cliente,
            productos: productosSeleccionados,
            subtotal: subtotal,
            iva: iva,
            total: total,
            metodoPago: metodoPago,
            formaPago: formaPago,
            usoCFDI: usoCFDI
        )
        
        if let xmlData = generarXML(factura: factura) {
            guardarFacturaEnHistorial(factura: factura, xml: xmlData)
            UserDefaults.standard.set(folioFactura, forKey: "ultimoFolio")
            folioFactura += 1
            
            mensajeAlerta = "Factura \(factura.folio) generada correctamente"
            mostrarAlerta = true
            
            productosSeleccionados.removeAll()
            clienteSeleccionado = nil
        } else {
            mensajeAlerta = "Error al generar el XML de la factura"
            mostrarAlerta = true
        }
    }
    
    private func generarXML(factura: Factura) -> Data? {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        let fechaFormateada = dateFormatter.string(from: factura.fecha)
        
        let xmlString = """
        <cfdi:Comprobante 
            xmlns:cfdi="http://www.sat.gob.mx/cfd/4" 
            xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" 
            xsi:schemaLocation="http://www.sat.gob.mx/cfd/4 http://www.sat.gob.mx/sitio_internet/cfd/4/cfdv40.xsd" 
            Version="4.0" 
            Serie="A" 
            Folio="\(factura.folio)" 
            Fecha="\(fechaFormateada)" 
            Sello="" 
            FormaPago="\(factura.formaPago)" 
            NoCertificado="" 
            Certificado="" 
            SubTotal="\(factura.subtotal)" 
            Moneda="MXN" 
            Total="\(factura.total)" 
            TipoDeComprobante="I" 
            MetodoPago="\(factura.metodoPago)" 
            LugarExpedicion="\(factura.empresa.direccion)" 
            Exportacion="01">
            
            <cfdi:Emisor 
                Rfc="\(factura.empresa.rfc)" 
                Nombre="\(factura.empresa.nombre)" 
                RegimenFiscal="601"/>
                
            <cfdi:Receptor 
                Rfc="\(factura.cliente.rfc)" 
                Nombre="\(factura.cliente.nombre)" 
                DomicilioFiscalReceptor="\(factura.cliente.direccion)" 
                RegimenFiscalReceptor="601" 
                UsoCFDI="\(factura.usoCFDI)"/>
                
            <cfdi:Conceptos>
                \(generarConceptosXML(productos: factura.productos))
            </cfdi:Conceptos>
            
            <cfdi:Impuestos TotalImpuestosTrasladados="\(factura.iva)">
                <cfdi:Traslados>
                    <cfdi:Traslado 
                        Base="\(factura.subtotal)" 
                        Impuesto="002" 
                        TipoFactor="Tasa" 
                        TasaOCuota="0.160000" 
                        Importe="\(factura.iva)"/>
                </cfdi:Traslados>
            </cfdi:Impuestos>
        </cfdi:Comprobante>
        """
        
        return xmlString.data(using: .utf8)
    }
    
    private func generarConceptosXML(productos: [(producto: Producto, cantidad: Int)]) -> String {
        var conceptosXML = ""
        
        for item in productos {
            let importe = item.producto.precio * Double(item.cantidad)
            let descripcion = item.producto.nombre.replacingOccurrences(of: "&", with: "&amp;")
            
            conceptosXML += """
            <cfdi:Concepto 
                ClaveProdServ="01010101" 
                NoIdentificacion="\(item.producto.id.uuidString)" 
                Cantidad="\(item.cantidad)" 
                ClaveUnidad="H87" 
                Unidad="Pieza" 
                Descripcion="\(descripcion)" 
                ValorUnitario="\(item.producto.precio)" 
                Importe="\(importe)" 
                ObjetoImp="02">
                <cfdi:Impuestos>
                    <cfdi:Traslados>
                        <cfdi:Traslado 
                            Base="\(importe)" 
                            Impuesto="002" 
                            TipoFactor="Tasa" 
                            TasaOCuota="0.160000" 
                            Importe="\(importe * 0.16)"/>
                    </cfdi:Traslados>
                </cfdi:Impuestos>
            </cfdi:Concepto>
            """
        }
        
        return conceptosXML
    }
    
    private func guardarFacturaEnHistorial(factura: Factura, xml: Data) {
        var facturasExistentes: [Factura] = []
        
        if let data = UserDefaults.standard.data(forKey: "facturas"),
           let decoded = try? JSONDecoder().decode([Factura].self, from: data) {
            facturasExistentes = decoded
        }
        
        facturasExistentes.append(factura)
        
        if let data = try? JSONEncoder().encode(facturasExistentes) {
            UserDefaults.standard.set(data, forKey: "facturas")
            
            guard let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
                return
            }
            
            let xmlFileName = "Factura_\(factura.folio).xml"
            let fileURL = documentsDirectory.appendingPathComponent(xmlFileName)
            
            do {
                try xml.write(to: fileURL)
                print("XML guardado en: \(fileURL.path)")
            } catch {
                print("Error al guardar XML: \(error)")
            }
        }
    }
}

// Modelos auxiliares
struct Empresa: Codable {
    var nombre: String
    var rfc: String
    var direccion: String
}

struct Factura: Codable, Identifiable {
    let id = UUID()
    let folio: Int
    let fecha: Date
    let empresa: Empresa
    let cliente: Cliente
    let productos: [(producto: Producto, cantidad: Int)]
    let subtotal: Double
    let iva: Double
    let total: Double
    let metodoPago: String
    let formaPago: String
    let usoCFDI: String
    var pdfFileName: String  // ej. "factura1234.pdf"
    var xmlFileName: String  // ej. "factura1234.xml"
    // Inicializador que usas para crear nuevas facturas
    init(
        folio: Int,
        fecha: Date,
        empresa: Empresa,
        cliente: Cliente,
        productos: [(producto: Producto, cantidad: Int)],
        subtotal: Double,
        iva: Double,
        total: Double,
        metodoPago: String,
        formaPago: String,
        usoCFDI: String
    ) {
        self.folio = folio
        self.fecha = fecha
        self.empresa = empresa
        self.cliente = cliente
        self.productos = productos
        self.subtotal = subtotal
        self.iva = iva
        self.total = total
        self.metodoPago = metodoPago
        self.formaPago = formaPago
        self.usoCFDI = usoCFDI
        self.pdfFileName = ""
        self.xmlFileName = ""
    }

    enum CodingKeys: String, CodingKey {
        case folio, fecha, empresa, cliente, productos, subtotal, iva, total, metodoPago, formaPago, usoCFDI
    }

    enum ProductoFacturaKeys: String, CodingKey {
        case producto, cantidad
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        folio = try container.decode(Int.self, forKey: .folio)
        fecha = try container.decode(Date.self, forKey: .fecha)
        empresa = try container.decode(Empresa.self, forKey: .empresa)
        cliente = try container.decode(Cliente.self, forKey: .cliente)

        var productosContainer = try container.nestedUnkeyedContainer(forKey: .productos)
        var productosTemp: [(producto: Producto, cantidad: Int)] = []

        while !productosContainer.isAtEnd {
            let productoContainer = try productosContainer.nestedContainer(keyedBy: ProductoFacturaKeys.self)
            let producto = try productoContainer.decode(Producto.self, forKey: .producto)
            let cantidad = try productoContainer.decode(Int.self, forKey: .cantidad)
            productosTemp.append((producto: producto, cantidad: cantidad))
        }
        productos = productosTemp

        subtotal = try container.decode(Double.self, forKey: .subtotal)
        iva = try container.decode(Double.self, forKey: .iva)
        total = try container.decode(Double.self, forKey: .total)
        metodoPago = try container.decode(String.self, forKey: .metodoPago)
        formaPago = try container.decode(String.self, forKey: .formaPago)
        usoCFDI = try container.decode(String.self, forKey: .usoCFDI)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(folio, forKey: .folio)
        try container.encode(fecha, forKey: .fecha)
        try container.encode(empresa, forKey: .empresa)
        try container.encode(cliente, forKey: .cliente)

        var productosContainer = container.nestedUnkeyedContainer(forKey: .productos)
        for item in productos {
            var productoContainer = productosContainer.nestedContainer(keyedBy: ProductoFacturaKeys.self)
            try productoContainer.encode(item.producto, forKey: .producto)
            try productoContainer.encode(item.cantidad, forKey: .cantidad)
        }

        try container.encode(subtotal, forKey: .subtotal)
        try container.encode(iva, forKey: .iva)
        try container.encode(total, forKey: .total)
        try container.encode(metodoPago, forKey: .metodoPago)
        try container.encode(formaPago, forKey: .formaPago)
        try container.encode(usoCFDI, forKey: .usoCFDI)
    }
}


#Preview {
    NavigationStack {
        FacturaView()
    }
}
