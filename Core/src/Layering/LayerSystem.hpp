#pragma once

#include "Layer.hpp"

#include <concepts>
#include <tuple>
#include <optional>

namespace Core::Layering {

	template <typename T>
	concept SingleDerivedLayer = std::derived_from<T, Layer> and (
									requires { requires &T::onAttach != &Layer::onAttach; } or 
									requires { requires &T::onDetach != &Layer::onDetach; } or
									requires { requires &T::onUpdate != &Layer::onUpdate; } or
									requires { requires &T::onRender != &Layer::onRender; } or
									requires { requires &T::onEvents != &Layer::onEvents; } or
									requires { requires &T::onTandem != &Layer::onTandem; }
								 );

	template <SingleDerivedLayer... DerivedLayers>
	class LayerSystem {

			LayerSystem(LayerSystem const&)            = delete;
			LayerSystem& operator=(LayerSystem const&) = delete;
			LayerSystem(LayerSystem&&)                 = delete;
			LayerSystem& operator=(LayerSystem&&)      = delete;

		public:

			LayerSystem() {
				std::apply(
				    [](auto&... optional_layer) {
					    ((optional_layer ? optional_layer.onAttach() : void()), ...);
				    },
				    m_layerStack);
			}

			~LayerSystem() {

			}

			void updates(float dTime) {

			}

			void renders() {

			}

			void handleEvents() {

			}

			void tandems() {

			}

		private:

			

			std::tuple<std::optional<DerivedLayers>...> m_layerStack;
	};

}
