#pragma once

namespace Core::Layering {

	class Layer {

			Layer(Layer const&)            = delete;
			Layer& operator=(Layer const&) = delete;

		public:

			Layer(Layer&&) noexcept            = default;
			Layer& operator=(Layer&&) noexcept = default;

			 Layer() = default;
			~Layer() = default;

			void onAttach()					{}
			void onDetach()					{}
			void onUpdate(float deltaTime)	{}
			void onRender()					{}
			void onEvents()					{}
			void onTandem()					{}
	};

}
